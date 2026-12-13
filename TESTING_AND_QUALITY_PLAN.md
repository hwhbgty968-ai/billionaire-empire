# TESTING & QUALITY ASSURANCE PLAN — AVERON

**Last Updated:** 2026-12-13  
**Guiding Rule:** Never claim a feature works in Roblox Studio unless it has genuinely been tested in Roblox Studio. Separate **CLI-verified static/unit tests** from **Live Studio Runtime tests**.

---

## 1. Four-Tier Testing Pyramid

### Tier 1 — Automated CLI Static & Compile Checks (Runs on Every Commit via `./tests/verify_build.sh`)
- `luau-compile` bytecode check on 100% of `.luau` files (currently 53/53 passing).
- Rojo DataModel XML audit: 0 broken `require()` paths, 0 circular `require()` cycles, 100% `Remotes` name parity across server & client, valid `Enum.*` usages.
- `rojo build -o build/billionaire-empire.rbxl` clean packaging check.

### Tier 2 — Automated Luau Unit & Invariant Tests (`tests/run_tests.luau`)
Currently 22/22 passing; expand each phase to cover:
- **Economy & Stock Invariants:** Conservation of funds on transfers, non-negative cash/bank floors, loan interest bounds, order-book matching without share/cash duplication, inflation/recession clamps.
- **Housing & Hardship Safety:** Proof that a `$0` evicted player always has a valid, reachable recovery path (shelter + free entry-level side hustle) with zero soft-locks.
- **Geometry & Placement Math:** Plot/parcel bounds, rotation, business footprint exclusion, and template bounds.
- **Schema Migrations:** Round-trip tests feeding `v1`..`v6` mock saves into `MigrateAndValidate()` and verifying lossless upgrade to `v7+`.
- **Security Validation:** Rejecting `NaN`, `inf`, `-inf`, negative quantities, oversized strings, and unknown catalog IDs.

### Tier 3 — Live Roblox Studio Play Solo & Mobile Emulator (Via Mac Rojo Live Sync)
Executed on Mac after every phase milestone:
- **Opening Experience:** New player spawns cleanly in Starter Apartment with `$1,000` + Smartphone; 0 red errors in Output window.
- **World & Streaming:** Walk/drive across districts; verify lighting, day/night, weather, signage, and `StreamingEnabled` transitions.
- **Core Loops:** Careers, side hustles, rent/bills, business founding/upgrades, stock trades, boxing gym training, vehicle driving, physical interactions.
- **UI & Input:** PC mouse/keyboard, Mobile Emulator touch controls (including touch placement & Smartphone sizing), and Gamepad navigation.

### Tier 4 — Multi-Client Local Server & Persistence Stress Testing (Roblox Studio 2–4 Players)
- **DataStore Save/Rejoin:** Enable Studio API Services, mutate cash/businesses/housing/relationships/stocks, leave, rejoin, verify exact restoration and session-lock protection.
- **Multiplayer Isolation:** 2+ clients verifying plot/apartment protection, consent-based marriage/partnerships, trading anti-duplication, and simultaneous stock orders.
- **Performance Profiling:** Roblox Studio MicroProfiler & Developer Console (`F9`) memory/FPS checks under max active NPC pool.

---

## 2. Release Gate Criteria (Before Any Phase Merges to `main`)
1. `./tests/verify_build.sh` exits `0` with 0 compile errors and 0 failing unit tests.
2. Live Rojo sync into Roblox Studio verified with 0 fatal Output errors.
3. All documentation (`PROJECT_STATUS.md`, `TESTING_REPORT.md`, `KNOWN_ISSUES.md`) updated honestly with what was tested vs. untested.
