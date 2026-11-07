# Kardashev GDD — Earth Steward (v1)

Config is the contract. This document names the loop. Numbers, copy, unlocks, and flags live in `config/`.

## Fantasy

Humanity sits near **K ≈ 0.73** on Sagan’s index

`K = (log10(P) − 6) / 10`

Type 1 is `P = 10^16 W` → **K = 1.0**. The player does not conquer space. They close Earth’s **Planetary Energy Ledger** without collapsing Peace, Fair Share, Habitat, Health, or Kinship.

Signature: a **dawn terminator ring** around Earth. Aligned work advances the ring. Force (detonate, hard landing, exclusion, habitat wipe) **drops K** and can lock stations.

Type 2 (`dyson_draft`) and Type 3 (`galaxy_choir`) are easter eggs only.

## Boot (gate tree)

`config/gates.json` walks:

boot → presentation (goodie | reality) → topics → social → buddy → locale → ready

- **Goodie:** same ids, metaphor, no graphic harm.
- **Reality:** same ids, harder tradeoffs. Parent/school topic packs.
- Social: solo, friend code, school room, public board (13+). **No free-text kid-to-kid chat.** Emotes only.
- Buddy: offline field notes. Parent LLM key is a flag, not the default.
- Scoreboards scope by presentation + topic-set hash.

## Campaign

Story spine `config/story.json` — The Planetary Threshold.

| Chapter | Unlocks | K target |
|---|---|---|
| wake | energy | 0.78 |
| hold_fire | peace | 0.86 |
| soft_ground | habitat | 0.94 |
| threshold | — | 1.0 |

## Stations

| Id | v1 | Game | Win | Fail |
|---|---|---|---|---|
| energy | playable | Insolation Weave | Links across the moving terminator | Night swallows a day-only source |
| peace | playable | Peace Protocol | Hold to convert sparks into moons | Detonate (X) or three ground hits |
| habitat | playable | Kin Ark | Soft-land cargo on the matching biome | Hard impact / wrong pad |
| health | stub | White Cell | — | — |
| fair_share | stub | Fair Grid | — | — |
| knowledge | stub | Knowledge duel | Field notes already run after each v1 station | — |
| kinship | stub | Mind Harbor | — | — |

Each playable station: one action scene + one adaptive knowledge set + egg chance.

## Scoring

`config/scoring.json`. Reward correctness, few attempts, coordination, K-aligned actions. **No points for time-on-device.** Adaptive bloom / physics noise after clean wins.

## Buddy

Offline FAQ + guardrails (`config/guardrails/`). Off-goal (harm, NSFW, slurs, terror, cruelty, “break the planet for points”) is refused in character.

## Net

Rust authority, 10–15 Hz (`config/multiplayer.json`). Server owns rooms, scoped boards, share codes. Client predicts only local ship/lander.

## Look

Void `#07080C`. Accent solar gold `#F5C542`. Success Earth teal. Fail Mars rust. Tokens in `config/theme.json`. Atkinson Hyperlegible + Sora (OFL), else system sans.

## What stays in code

Physics integrators, input, net serialization, render, loaders.

## What never stays in code

Topics, copy, unlocks, scoring weights, LLM endpoints, flags, locales, eggs, IAP, room size, difficulty knobs.
