# TESTING REPORT — AVERON (`2.0.0-prompt2`)

**Last Run:** 2026-12-13 (Branch `feat/averon-prompt-2`)  
**Environment:** Linux VM (`luau 0.750`, `rojo 7.7.1`)

## Automated Verification Results (`./tests/verify_build.sh`)

### 1. Luau Bytecode Compilation (`luau-compile`)
- **Files Checked:** 59 `.luau` files across `src/` and `tests/`
- **Result:** **PASS** (59/59 compiled cleanly with 0 errors)

### 2. Luau Unit & Migration Tests (`luau tests/run_tests.luau`)
- **Total Tests:** **27 passed, 0 failed**
- **New Prompt 2 Tests Verified:**
  - New AVERON player starts with `$1,000` Cash, `$0` BankBalance, `starter_apartment`, zero businesses/careers, Schema `v7` — **PASS**
  - Non-destructive Schema `v6 → v7` migration preserves 100% of existing `Cash`, `LifetimeEarnings`, `Businesses`, `Structures`, `Employees`, `Upgrades`, `UnlockedDistricts`, `Collectibles`, `ClaimedQuests`, `PrestigeLevel`, `ShowcaseLikes`, `OwnedPasses`, `ProcessedReceipts`, and `CreatedAt` — **PASS**
  - Corrupt `NaN` / negative / invalid Housing & Career inputs sanitize safely without crashing — **PASS**
  - `HousingCatalog` guarantees free `community_shelter`, affordable `starter_apartment`, and `$250` Hardship Recovery Grant — **PASS**
  - `CareerCatalog` defines 6 playable careers (5 ranks each, strictly scaling pay) and 4 combinable side hustles (Lv 1–10 strictly scaling payouts) — **PASS**
  - All 5 `MonetisationCatalog` IDs remain strictly `0` placeholders — **PASS**

### 3. Rojo Binary Place Build (`rojo build -o build/billionaire-empire.rbxl`)
- **Result:** **PASS** — Produced `build/billionaire-empire.rbxl` (`129 KB`) with `Workspace.StreamingEnabled = true`.

## Live Roblox Studio Verification Status
- **Prompt 2 Branch (`feat/averon-prompt-2`):** **NOT YET PLAYTESTED IN ROBLOX STUDIO** (requires owner Play Solo test on Mac via `git fetch origin && git checkout feat/averon-prompt-2` or opening `build/billionaire-empire.rbxl`).
