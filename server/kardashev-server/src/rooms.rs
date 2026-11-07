use std::collections::HashMap;
use std::sync::Mutex;

use anyhow::{bail, Result};
use kardashev_config::{apply_force_drop, k_from_power, power_from_k, AppConfig};
use rand::Rng;
use serde_json::Value;
use std::sync::Arc;

use crate::protocol::ServerMsg;

struct Room {
    scope: String,
    k: f64,
    players: u32,
}

struct Inner {
    rooms: HashMap<String, Room>,
    boards: HashMap<String, Vec<Value>>,
}

pub struct Hub {
    config: Arc<AppConfig>,
    inner: Mutex<Inner>,
}

impl Hub {
    pub fn new(config: Arc<AppConfig>) -> Self {
        Self {
            config,
            inner: Mutex::new(Inner {
                rooms: HashMap::new(),
                boards: HashMap::new(),
            }),
        }
    }

    pub fn create_room(&self, kind: &str, scope: &str, k: f64) -> Result<String> {
        if kind == "public_board" {
            bail!("public board is scores only");
        }
        let code = mint_code();
        self.insert_room(&code, scope, k);
        Ok(code)
    }

    pub fn join(&self, code: &str, scope: &str, k: f64) -> Result<()> {
        let mut inner = lock(&self.inner)?;
        match inner.rooms.get_mut(code) {
            Some(room) => {
                if room.scope != scope {
                    bail!("scope mismatch");
                }
                room.players = room.players.saturating_add(1);
                if k > 0.0 {
                    room.k = k;
                }
                Ok(())
            }
            None => {
                drop(inner);
                self.insert_room(code, scope, k);
                Ok(())
            }
        }
    }

    pub fn leave(&self, code: &str) {
        if let Ok(mut inner) = lock(&self.inner) {
            if let Some(room) = inner.rooms.get_mut(code) {
                room.players = room.players.saturating_sub(1);
            }
        }
    }

    pub fn submit_score(&self, scope: &str, entry: Value) {
        if let Ok(mut inner) = lock(&self.inner) {
            inner.boards.entry(scope.to_string()).or_default().push(entry);
        }
    }

    pub fn board(&self, scope: &str) -> ServerMsg {
        let entries = lock(&self.inner)
            .ok()
            .and_then(|inner| inner.boards.get(scope).cloned())
            .unwrap_or_default();
        ServerMsg::Board {
            scope: scope.to_string(),
            entries,
        }
    }

    pub fn share(&self, requested: Option<&str>, scope: &str, k: f64) -> String {
        let code = requested
            .filter(|c| c.len() == 6)
            .map(str::to_string)
            .unwrap_or_else(mint_code);
        self.insert_room(&code, scope, k);
        code
    }

    pub fn apply_ledger(&self, code: &str, _scope: &str, event: &Value) {
        if let Ok(mut inner) = lock(&self.inner) {
            if let Some(room) = inner.rooms.get_mut(code) {
                let force = event.get("force").and_then(Value::as_bool).unwrap_or(false);
                let multiply = event
                    .get("power_multiply")
                    .and_then(Value::as_f64)
                    .unwrap_or(1.0);
                if force && multiply < 1.0 {
                    let power = apply_force_drop(power_from_k(room.k), multiply);
                    room.k = k_from_power(power);
                } else if multiply > 1.0 {
                    room.k = k_from_power(power_from_k(room.k) * multiply).min(1.0);
                }
            }
        }
    }

    pub fn snapshot(&self, code: &str) -> Option<ServerMsg> {
        let inner = lock(&self.inner).ok()?;
        let room = inner.rooms.get(code)?;
        Some(ServerMsg::Snapshot {
            k: room.k,
            players: room.players,
            scope: room.scope.clone(),
        })
    }

    pub fn tick(&self) {
        // Interest-managed snapshots stay pull-based in v1; tick keeps rooms warm.
        let _ = self.config.tick_hz();
    }

    fn insert_room(&self, code: &str, scope: &str, k: f64) {
        if let Ok(mut inner) = lock(&self.inner) {
            inner.rooms.entry(code.to_string()).or_insert(Room {
                scope: scope.to_string(),
                k: if k > 0.0 {
                    k
                } else {
                    self.config.start_k()
                },
                players: 1,
            });
        }
    }
}

fn mint_code() -> String {
    const ALPHABET: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    let mut rng = rand::rng();
    (0..6)
        .map(|_| ALPHABET[rng.random_range(0..ALPHABET.len())] as char)
        .collect()
}

fn lock(mutex: &Mutex<Inner>) -> Result<std::sync::MutexGuard<'_, Inner>> {
    mutex
        .lock()
        .map_err(|_| anyhow::anyhow!("room lock poisoned"))
}

#[cfg(test)]
#[allow(clippy::expect_used, clippy::unwrap_used)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    fn hub() -> Hub {
        let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../config");
        Hub::new(Arc::new(AppConfig::load(&root).unwrap()))
    }

    #[test]
    fn create_room_should_mint_six_char_code() {
        let hub = hub();
        let code = hub.create_room("friend_code", "goodie:", 0.73).unwrap();
        assert_eq!(code.len(), 6);
    }

    #[test]
    fn apply_ledger_force_should_drop_room_k() {
        let hub = hub();
        let code = hub.create_room("friend_code", "goodie:", 0.73).unwrap();
        hub.apply_ledger(
            &code,
            "goodie:",
            &serde_json::json!({"force": true, "power_multiply": 0.7}),
        );
        let snap = hub.snapshot(&code).unwrap();
        match snap {
            ServerMsg::Snapshot { k, .. } => assert!(k < 0.73),
            _ => panic!("expected snapshot"),
        }
    }

    #[test]
    fn boards_should_stay_scoped() {
        let hub = hub();
        hub.submit_score("goodie:", serde_json::json!({"points": 10}));
        hub.submit_score("reality:war", serde_json::json!({"points": 99}));
        match hub.board("goodie:") {
            ServerMsg::Board { entries, .. } => assert_eq!(entries.len(), 1),
            _ => panic!("board"),
        }
    }
}
