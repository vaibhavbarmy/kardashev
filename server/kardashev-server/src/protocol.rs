use serde::{Deserialize, Serialize};
use serde_json::Value;

#[derive(Debug, Deserialize)]
#[serde(tag = "t", rename_all = "snake_case")]
pub enum ClientMsg {
    Hello {
        #[serde(default)]
        #[allow(dead_code)]
        client_id: String,
        #[serde(default)]
        #[allow(dead_code)]
        presentation: String,
    },
    CreateRoom {
        kind: String,
        #[serde(default)]
        scope: String,
        #[serde(default)]
        k: f64,
    },
    JoinRoom {
        code: String,
        #[serde(default)]
        scope: String,
        #[serde(default)]
        k: f64,
    },
    ScoreSubmit {
        entry: Value,
        scope: String,
    },
    ShareCreate {
        scope: String,
        #[serde(default)]
        k: f64,
        code: Option<String>,
    },
    Emote {
        id: String,
    },
    LedgerEvent {
        event: Value,
        #[serde(default)]
        scope: String,
    },
    Chat {
        #[serde(default)]
        #[allow(dead_code)]
        text: String,
    },
}

#[derive(Debug, Serialize)]
#[serde(tag = "t", rename_all = "snake_case")]
pub enum ServerMsg {
    Welcome { protocol: u64, tick_hz: u32 },
    ShareCode { code: String },
    Snapshot { k: f64, players: u32, scope: String },
    Board { scope: String, entries: Vec<Value> },
    Error { kid_safe: String },
}
