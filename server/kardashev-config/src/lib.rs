//! Shared config loader. Unknown keys are ignored; required keys fail load.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use serde_json::Value;
use thiserror::Error;

const REQUIRED: &[&str] = &[
    "app.json",
    "render.json",
    "theme.json",
    "locales.json",
    "gates.json",
    "scoring.json",
    "multiplayer.json",
    "cosmetics.json",
    "audio.json",
    "buddy.json",
    "story.json",
    "emotes.json",
    "assets_manifest.json",
    "presentations/goodie.json",
    "presentations/reality.json",
];

#[derive(Debug, Error)]
pub enum ConfigError {
    #[error("config path missing: {0}")]
    MissingRoot(PathBuf),
    #[error("missing file {0}")]
    MissingFile(String),
    #[error("invalid json {0}: {1}")]
    InvalidJson(String, serde_json::Error),
    #[error("missing schema_version in {0}")]
    MissingSchema(String),
    #[error("missing key {1} in {0}")]
    MissingKey(String, String),
}

#[derive(Debug, Clone)]
pub struct AppConfig {
    pub root: PathBuf,
    files: BTreeMap<String, Value>,
}

impl AppConfig {
    pub fn load(root: &Path) -> Result<Self, ConfigError> {
        if !root.is_dir() {
            return Err(ConfigError::MissingRoot(root.to_path_buf()));
        }
        let mut files = BTreeMap::new();
        for rel in REQUIRED {
            let value = read_object(root, rel)?;
            files.insert((*rel).to_string(), value);
        }
        load_dir(root, "games", &mut files)?;
        load_dir(root, "stations", &mut files)?;
        load_dir(root, "guardrails", &mut files)?;
        load_dir(root, "eggs", &mut files)?;
        Ok(Self {
            root: root.to_path_buf(),
            files,
        })
    }

    pub fn file(&self, rel: &str) -> Option<&Value> {
        self.files.get(rel)
    }

    pub fn tick_hz(&self) -> u32 {
        self.file("multiplayer.json")
            .and_then(|v| v.get("tick_hz"))
            .and_then(Value::as_u64)
            .unwrap_or(12)
            .clamp(10, 15) as u32
    }

    pub fn protocol_version(&self) -> u64 {
        self.file("multiplayer.json")
            .and_then(|v| v.get("protocol_version"))
            .and_then(Value::as_u64)
            .unwrap_or(1)
    }

    pub fn no_free_text_chat(&self) -> bool {
        self.file("multiplayer.json")
            .and_then(|v| v.get("no_free_text_chat"))
            .and_then(Value::as_bool)
            .unwrap_or(true)
    }

    pub fn max_message_bytes(&self) -> usize {
        self.file("multiplayer.json")
            .and_then(|v| v.get("max_message_bytes"))
            .and_then(Value::as_u64)
            .unwrap_or(8192) as usize
    }

    pub fn start_k(&self) -> f64 {
        self.file("scoring.json")
            .and_then(|v| v.get("k_formula"))
            .and_then(|v| v.get("start_k"))
            .and_then(Value::as_f64)
            .unwrap_or(0.73)
    }

    pub fn allowed_emotes(&self) -> Vec<String> {
        self.file("emotes.json")
            .and_then(|v| v.get("presets"))
            .and_then(Value::as_array)
            .map(|rows| {
                rows.iter()
                    .filter_map(|row| row.get("id").and_then(Value::as_str).map(str::to_string))
                    .collect()
            })
            .unwrap_or_default()
    }

    pub fn kid_safe_error(&self) -> String {
        self.file("app.json")
            .and_then(|v| v.get("kid_safe_boot_error"))
            .and_then(Value::as_str)
            .unwrap_or("Ask a grown-up to check the game files.")
            .to_string()
    }
}

pub fn k_from_power(power_watts: f64) -> f64 {
    let power = power_watts.max(1.0);
    (power.log10() - 6.0) / 10.0
}

pub fn power_from_k(k: f64) -> f64 {
    10f64.powf(6.0 + 10.0 * k)
}

pub fn apply_force_drop(power_watts: f64, multiply: f64) -> f64 {
    (power_watts * multiply).max(1.0e9)
}

pub fn topic_scope(presentation: &str, topic_ids: &[String]) -> String {
    let mut ids = topic_ids.to_vec();
    ids.sort();
    let joined = ids.join(",");
    format!("{presentation}:{joined}")
}

fn read_object(root: &Path, rel: &str) -> Result<Value, ConfigError> {
    let path = root.join(rel);
    let text = fs::read_to_string(&path).map_err(|_| ConfigError::MissingFile(rel.to_string()))?;
    let value: Value =
        serde_json::from_str(&text).map_err(|err| ConfigError::InvalidJson(rel.to_string(), err))?;
    if value.get("schema_version").is_none() {
        return Err(ConfigError::MissingSchema(rel.to_string()));
    }
    if rel == "scoring.json" && value.pointer("/k_formula/start_k").is_none() {
        return Err(ConfigError::MissingKey(
            rel.to_string(),
            "k_formula.start_k".to_string(),
        ));
    }
    Ok(value)
}

fn load_dir(root: &Path, name: &str, files: &mut BTreeMap<String, Value>) -> Result<(), ConfigError> {
    let dir = root.join(name);
    if !dir.is_dir() {
        return Ok(());
    }
    let entries = fs::read_dir(&dir).map_err(|_| ConfigError::MissingFile(name.to_string()))?;
    for entry in entries.flatten() {
        let path = entry.path();
        if path.extension().and_then(|e| e.to_str()) != Some("json") {
            continue;
        }
        let rel = format!(
            "{name}/{}",
            path.file_name().and_then(|n| n.to_str()).unwrap_or("x.json")
        );
        files.insert(rel.clone(), read_object(root, &rel)?);
    }
    Ok(())
}

#[cfg(test)]
#[allow(clippy::expect_used, clippy::unwrap_used)]
mod tests {
    use super::*;

    fn repo_config() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../config")
    }

    #[test]
    fn load_should_accept_repo_config_tree() {
        let cfg = AppConfig::load(&repo_config()).expect("config");
        assert!(cfg.file("app.json").is_some());
        assert!((10..=15).contains(&cfg.tick_hz()));
        assert!(cfg.no_free_text_chat());
    }

    #[test]
    fn k_from_power_should_round_trip_start_k() {
        let start = 0.73;
        let power = power_from_k(start);
        let back = k_from_power(power);
        assert!((back - start).abs() < 1e-10);
    }

    #[test]
    fn apply_force_drop_should_lower_k() {
        let start_p = power_from_k(0.73);
        let next = apply_force_drop(start_p, 0.7);
        assert!(k_from_power(next) < k_from_power(start_p));
    }

    #[test]
    fn topic_scope_should_sort_ids() {
        assert_eq!(
            topic_scope("goodie", &["war".into(), "ubi".into()]),
            "goodie:ubi,war"
        );
    }
}
