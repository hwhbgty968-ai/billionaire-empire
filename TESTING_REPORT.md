# TESTING REPORT — AVERON

**Last Run:** 2026-12-14  
**Environment:** Linux VM (`luau 0.750`, `rojo 7.7.1`)

## Phase 0 Verification — `feat/averon-prompt-3` (`8560f85`)

| Check | Status | Command | Result |
| :--- | :--- | :--- | :--- |
| Luau Compile | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `Compiled 69 Luau files cleanly.` |
| Unit Tests | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `30 passed, 0 failed` |
| Rojo Place Build | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `build/billionaire-empire.rbxl` (`181K` / `184,517` bytes) |
| Roblox Studio Play Solo | **NOT RUN** | N/A (Linux VM has no Roblox Studio) | Pending owner manual test on Mac |

## Phase 1 Verification — `feat/averon-economy-staffing` (Schema `v9`, additive)

| Check | Status | Command | Result |
| :--- | :--- | :--- | :--- |
| Luau Compile | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `Compiled 71 Luau files cleanly.` (0 errors) |
| Unit Tests | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `37 passed, 0 failed` (including Manager-only `$0` proof, unassigned staff `0` capacity proof, `v7 -> v9` realistic fixture, out-of-stock `0` sales, `2.50x` multiplier hard ceiling) |
| Economy Balance Simulation | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" luau tests/economy_sim.luau` | Starter kiosk payback: `11.6 min` properly staffed (`LOSS` when unstaffed, unassigned, missing role, or manager-only); ladder paybacks `5.8–11.6 min`; extreme multiplier capped at `2.500x` |
| Rojo Place Build | **PASSED** | `PATH="/home/antigravity/.local/bin:$PATH" ./tests/verify_build.sh` | `build/billionaire-empire.rbxl` (`195K`) |
| Roblox Studio Play Solo | **NOT RUN** | N/A (Linux VM has no Roblox Studio) | Pending owner manual test on Mac |

## Schema `v8 -> v9` Rollback Note
- **DataStore Namespace:** Unchanged (`BillionaireEmpire_PlayerData_v1`).
- **Additive Fields Only:** `EmployeeSave.BusinessId`, `EmployeeSave.UnpaidCycles`, `StockPositionSave.LastBoughtAt`.
- **Reversibility:** Rolling back to `v8` (`feat/averon-prompt-3`) is completely safe: `v8` `PlayerDataMigration.MigrateAndValidate` ignores unknown optional fields and preserves 100% of Cash, BankBalance, Businesses, Employees, Housing, Careers, Relationships, BusinessOps, and StockPortfolio data.
