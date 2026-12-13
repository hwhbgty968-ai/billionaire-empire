# BILLIONAIRE EMPIRE

**START SMALL. THINK BIG. BUILD EVERYTHING.**

A modern Roblox business simulator, tycoon, and city builder built in Luau with Rojo.

## Overview

Players start in the **Starter District** with an assigned plot and `$500` in seed capital. They found businesses, build custom architecture on their plot, reinvest profits into upgrades, and grow their net worth from **Entrepreneur** to **Global Tycoon**.

## Repository & Tooling

- **Language:** Luau (`--!strict`)
- **Project Sync / Build:** [Rojo](https://rojo.space/) (`default.project.json`)
- **Automated Verification:** `tests/verify_build.sh` (compiles all `.luau` files via `luau-compile`, runs Luau unit tests via `luau`, and builds `build/billionaire-empire.rbxl` via `rojo build`)

## Getting Started in Roblox Studio

### Option 1: Build a `.rbxl` file
```bash
rojo build -o build/billionaire-empire.rbxl
```
Open `build/billionaire-empire.rbxl` in Roblox Studio and press **Play**.

### Option 2: Live Sync with Rojo
```bash
rojo serve
```
Connect from Roblox Studio using the Rojo plugin.

## Running Tests

```bash
./tests/verify_build.sh
```

## Documentation

- [PROJECT_STATUS.md](PROJECT_STATUS.md) — Current phase completion & playable status
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — 8-phase master roadmap
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md) — Service & client/server architecture
- [TESTING_REPORT.md](TESTING_REPORT.md) — Automated and manual test verification log
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md) — Tracked limitations and open items

## Visual Design

- **Palette:** Deep Navy (`#0B1221`), Crisp White (`#F8FAFC`), Gold (`#F5B942`), Electric Blue (`#38BDF8`), Subtle Purple (`#8B5CF6`), Emerald Green (`#10B981`).
- **Original Assets:** All 3D structures, businesses, and world architecture are procedurally generated in Luau with original styling.
