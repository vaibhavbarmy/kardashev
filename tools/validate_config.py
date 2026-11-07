#!/usr/bin/env python3
"""Validate the Kardashev config/ tree. Stdlib only."""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "config"
INDEX_PATH = CONFIG / "schema" / "required_index.json"


class Failures(list):
    def check(self, cond: bool, msg: str) -> None:
        if not cond:
            self.append(msg)


def load_json(path: Path) -> object:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def main() -> int:
    fails = Failures()
    if not INDEX_PATH.is_file():
        print("missing config/schema/required_index.json", file=sys.stderr)
        return 2
    index = load_json(INDEX_PATH)
    assert isinstance(index, dict)

    for rel in index["files"]:
        path = CONFIG / rel
        fails.check(path.is_file(), f"missing file {rel}")
        if not path.is_file():
            continue
        data = load_json(path)
        fails.check(isinstance(data, dict), f"{rel} is not an object")
        if isinstance(data, dict):
            fails.check("schema_version" in data, f"{rel} missing schema_version")
            for key in index.get("required_keys", {}).get(rel, []):
                fails.check(key in data, f"{rel} missing {key}")

    for directory in index["directories"]:
        fails.check((CONFIG / directory).is_dir(), f"missing directory {directory}")

    for json_path in CONFIG.rglob("*.json"):
        if "schema" in json_path.parts and json_path.name.endswith(".schema.json"):
            continue
        try:
            payload = load_json(json_path)
        except json.JSONDecodeError as exc:
            fails.append(f"invalid json {json_path.relative_to(CONFIG)}: {exc}")
            continue
        if isinstance(payload, dict) and "schema_version" not in payload:
            if json_path.name.endswith(".schema.json"):
                continue
            fails.append(f"{json_path.relative_to(CONFIG)} missing schema_version")

    scoring = load_json(CONFIG / "scoring.json")
    if isinstance(scoring, dict):
        formula = scoring.get("k_formula", {})
        fails.check(formula.get("start_k") == 0.73, "k_formula.start_k must be 0.73")
        fails.check(formula.get("target_k") == 1.0, "k_formula.target_k must be 1.0")
        fails.check(scoring.get("points_for_time_on_device") is False, "no time-on-device points")
        start_k = float(formula["start_k"])
        start_p = 10 ** (6 + 10 * start_k)
        rebuilt = (math.log10(start_p) - 6.0) / 10.0
        fails.check(abs(rebuilt - start_k) < 1e-9, "Sagan K round-trip failed")

    games = {p.stem: load_json(p) for p in (CONFIG / "games").glob("*.json")}
    knowledge = {p.stem: load_json(p) for p in (CONFIG / "knowledge").glob("*.json")}
    for station_path in (CONFIG / "stations").glob("*.json"):
        station = load_json(station_path)
        if not isinstance(station, dict):
            continue
        game_id = station.get("game_id")
        fails.check(game_id in games, f"station {station_path.stem} unknown game_id {game_id}")
        know_id = station.get("knowledge_set")
        fails.check(know_id in knowledge, f"station {station_path.stem} unknown knowledge_set {know_id}")
        if station.get("playable"):
            game = games.get(str(game_id), {})
            fails.check(bool(game.get("scene")), f"playable station {station_path.stem} has empty scene")

    en_chrome = CONFIG / "i18n" / "en" / "chrome.json"
    en_games = CONFIG / "i18n" / "en" / "games.json"
    fails.check(en_chrome.is_file() and en_games.is_file(), "EN i18n missing")
    for locale in ("hi", "zh", "ar"):
        fails.check((CONFIG / "i18n" / locale / "chrome.json").is_file(), f"{locale} chrome missing")

    gates = load_json(CONFIG / "gates.json")
    if isinstance(gates, dict):
        ids = [node["id"] for node in gates.get("nodes", [])]
        fails.check(gates.get("root") in ids, "gates.root missing")
        fails.check("ready" in ids, "gate ready missing")

    mp = load_json(CONFIG / "multiplayer.json")
    if isinstance(mp, dict):
        fails.check(10 <= int(mp.get("tick_hz", 0)) <= 15, "tick_hz must be 10-15")
        fails.check(mp.get("no_free_text_chat") is True, "free-text chat must stay off")

    if fails:
        print("CONFIG INVALID")
        for item in fails:
            print(f" - {item}")
        return 1
    print("CONFIG OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
