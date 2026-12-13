# TECHNICAL ARCHITECTURE — BILLIONAIRE EMPIRE

**Version:** `1.0.0-rc1` | **Data Schema:** `v6` | **Total Luau Modules:** 53

## 1. Server Services (`src/server/Services/`)

| Service | Responsibility |
|---|---|
| `SecurityService` | Per-player sliding-window rate limiting across all actions, finite-number & string validation, exploit telemetry. |
| `PlayerDataService` | `DataStoreService` persistence with v1→v6 schema migrations, deep validation, exponential-backoff retries, Studio offline fallback, autosave, and `BindToClose`. |
| `EconomyService` | Server-authoritative cash ledger, revenue/expense/payroll/satisfaction/valuation/net-worth computation, multiplier stacking (Upgrades × Districts × Collections × Prestige × VIP × Boost × Event × Market × Employees × Satisfaction), `leaderstats` sync, and `StateUpdated` replication. |
| `WorldService` | Procedural Starter District (boulevard, welcome plaza, SpawnLocation, streetlamps, 6 `80x80` plots), 6 outer City District landmark spires & parks, and the secret `Founders Sky Vault`. |
| `PlotService` | Plot assignment, ownership protection, glowing borders, ownership pylons, teleportation, and leave cleanup. |
| `BusinessService` | Founding & upgrading across all 8 industries (11 businesses), district gating, 3D building generation, and 1-second server income/payroll loop. |
| `BuildingService` | Server-validated Place, Move, Delete (75% refund), 30-step exploit-safe Undo/Redo, one-click `ApplyTemplate`, plot bounds & business footprint exclusion, and Builder Pack 400-piece cap. |
| `EmployeeService` | Hiring across all 8 roles, Skill Lv 1–5 training, firing, and 3D uniformed staff NPCs. |
| `CustomerService` | Pooled lightweight CFrame-lerped NPC customers (no heavy Humanoid physics), satisfaction-driven purchase payouts, and floating `+$XX` popups. |
| `CityService` | Server-validated district unlocking and Fast Travel across all 7 districts. |
| `CollectionService` | Luxury collectibles purchasing and spawnable drivable `VehicleSeat` 3D vehicles with single-vehicle-per-player cleanup. |
| `SocialService` | Server player directory, plot visiting / business tours, session-deduplicated showcase likes, and permission-controlled partnerships. |
| `QuestService` | Live server-side quest/achievement progress evaluation & claiming plus non-punishing 20-hour Daily Rewards. |
| `PrestigeService` | `$1,000,000+` Net Worth Empire Reset granting permanent `+50%` revenue/level while preserving Collectibles & Achievements. |
| `EventService` | 6 rotating server-wide World Events, Dynamic World Market Index, and smooth `Lighting.ClockTime` cycle. |
| `LeaderboardService` | `OrderedDataStore` Top Net Worth global leaderboard with live in-server Studio fallback. |
| `PurchaseService` | Idempotent `MarketplaceService.ProcessReceipt` with `ProcessedReceipts` deduplication, GamePass verification, and safe placeholder (`0`) guards. |

## 2. Client Architecture (`src/client/`)
- **`State/ClientState.luau`:** Reactive read-only mirror of server `EconomySnapshot` + toast event bus.
- **`Controllers/BuildController.luau`:** 3D ghost preview, raycast placement, Grid/Fine snap, rotation, Move, Delete, Undo/Redo, PC + mobile touch controls.
- **`Controllers/AudioController.luau`:** UI/toast sound feedback with `M`-key mute toggle.
- **`UI/UIManager.luau` + `HudView.luau` + 11 Panels:** Complete responsive UI (`Home`, `Build`, `Businesses`, `Employees`, `Upgrades`, `City`, `Vehicles`, `Collections`, `Quests`, `Shop`, `Profile`), World Event banner, active Build Toolbar, and Photo Mode (`P`).
