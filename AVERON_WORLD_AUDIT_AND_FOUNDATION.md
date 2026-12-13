# AVERON — MASTER VISION, PROJECT AUDIT & DEVELOPMENT FOUNDATION

**Date:** 2026-12-13  
**Repository:** `https://github.com/hwhbgty968-ai/billionaire-empire`  
**Audited Branch / Commit:** `feat/averon-prompt-3` @ `61629ed` (`main` untouched @ `052d648`)  
**Scope:** Complete repository audit, architectural baseline, visual & non-flat terrain/elevation standards, risks, preservation guarantees, dependency map, and phased implementation plan. *(Zero risky rewrites performed.)*

---

## 1. Visual & World Identity (Synthesised from Owner Moodboard)

The 5 architectural reference images establish AVERON's target visual identity — a **realistic, cinematic coastal bay metropolis** built for Roblox performance:

1. **Coastal Bay, River & Harbor Geography:** A curving blue waterfront/bay and urban river separating dense downtown towers from hillside residential districts, crossed by suspension bridges, arterial steel-truss bridges, and coastal viaducts.
2. **Mandatory Multi-Level Terrain & Elevation (Zero Flat-Plate City):**
   - **Waterfront & Marina Basin (`Y = -4` to `Y = 4`)** — Crescent bay, promenade, marina piers, and harbor port.
   - **Downtown & Financial Terrace (`Y = 4` to `Y = 12`)** — Multi-lane curved boulevards, elevated expressway flyovers (`Y = 24`), underpasses/tunnels, pedestrian skybridges, and underground parking ramps (`Y = -12`).
   - **Midtown & Residential Hills (`Y = 12` to `Y = 44`)** — Gentle sloped arterial roads (max `8–12°` vehicle-safe grade), terraced housing plateaus, stone/concrete retaining walls, and green hillside parks.
   - **Scenic Mountain Backdrop & Coastal Headlands (`Y = 50+`)** — Layered atmospheric silhouettes framing the skyline without heavy collision geometry.
3. **Signature Architecture & Proportions:**
   - Sculptural flagship glass towers (curved twin towers, diagrid/helipad financial tower, terraced podiums) mixed with mid-rise apartments, walkable street-level storefronts, and enterable civic/business interiors.
   - Realistic road geometry: kerbs, pavements, lane markings, streetlamps, trees, and crosswalks.
4. **Lighting, Atmosphere & Weather (Roblox-Realistic):**
   - `Lighting.Technology = Enum.Technology.Future` (graceful fallback on low-end mobile), `Atmosphere` haze/aerial perspective, golden-hour sunset & crisp night skyline glow, `BloomEffect` + `ColorCorrectionEffect` tuned for readability, and dynamic weather (clear, mist/bay fog, rain).

---

## 2. Complete Existing Project Audit (69 Luau Files)

### Folder & Module Inventory
- **`src/shared/Config/` (15 modules):** `GameConfig` (v8, `2.1.0-prompt3`), `BusinessCatalog` (11 businesses / 8 industries), `BusinessChallengeCatalog`, `BuildCatalog` (20 items), `BuildTemplates` (3 templates), `CareerCatalog` (6 careers × 5 ranks + 4 side hustles), `CollectionCatalog` (5 vehicles + 11 collectibles), `DistrictCatalog` (7 districts), `EmployeeCatalog` (8 roles), `HousingCatalog` (5 homes + free Community Shelter), `MonetisationCatalog` (5 items, all `AssetId = 0`), `NpcCatalog` (8 named NPCs), `QuestCatalog`, `StockCatalog` (10 ASX companies / 6 sectors), `UpgradeCatalog`.
- **`src/shared/Types/` & `Utils/` & `Network/`:** `DataTypes` (Schema v8), `PlayerDataMigration` (pure testable `v1..v7 → v8` migration), `Remotes` (6 events + 46 functions), `Formatters`, `GridMath`, `Signal`.
- **`src/server/Services/` (23 services):**
  - Core & Persistence: `PlayerDataService`, `SecurityService`, `EconomyService`, `PlotService`, `WorldService`.
  - Life & Social: `HousingService`, `CareerService`, `RelationshipService`, `SocialService`.
  - Business & Economy: `BusinessService`, `BusinessOpsService`, `BuildingService`, `EmployeeService`, `CustomerService`, `StockExchangeService`, `NewsService`.
  - World & Progression: `CityService`, `CollectionService`, `EventService`, `QuestService`, `PrestigeService`, `LeaderboardService`, `PurchaseService`.
- **`src/server/Builders/` (1 module):** `StructureBuilder` (procedural 3D business & structure construction).
- **`src/client/` (22 modules):** `init.client.luau`, `ClientState`, `AudioController`, `BuildController`, `PhotoModeController`, `UIManager`, `HudView`, `Theme`, `SmartphoneUI`, 11 main panels (`src/client/UI/Panels/`), and 3 modular smartphone apps (`src/client/UI/PhoneApps/StockExchangeApp`, `BusinessOpsApp`, `RelationshipsApp`).
- **Rojo & Studio Integration:** `default.project.json` (`Workspace.StreamingEnabled = true`), `build/billionaire-empire.rbxl` (`181 KB`), `scripts/Start-Rojo-Sync.command`, and verified Mac Rojo live sync.

### Existing Features & Honest Status Matrix

| System | Status | Verification Level |
|---|---|---|
| Core Economy, Cash, Bank, Net Worth, Ranks | **Working** | CLI + Unit Tested + Studio Verified (Prompt 2) |
| Persistence (`BillionaireEmpire_PlayerData_v1`, Schema `v1..v7 → v8`) | **Working** | CLI + Unit Tested (mock v6→v8 & corrupt data) |
| Housing, Rent, Hardship Recovery & Community Shelter | **Working** | CLI + Unit Tested + Studio Verified (Prompt 2) |
| 6 Careers (5 ranks) & 4 Side Hustles | **Working** | CLI + Unit Tested + Studio Verified (Prompt 2) |
| Smartphone UI Shell (`Bank`, `Housing`, `Careers`, `Hustles`, `GPS`) | **Working** | Studio Verified (Prompt 2) |
| Businesses (11), Construction (20 items + undo/redo), Employees (8), Customers | **Working** | CLI + Studio Verified (v1/Prompt 2) |
| AVERON Stock Exchange (10 companies, charts, orders, dividends, News) | **Implemented** | CLI Compiled + Unit Tested — **Not yet Studio playtested** |
| Advanced Business Ops (supply, pricing, branches, rivals, challenges) | **Implemented** | CLI Compiled + Unit Tested — **Not yet Studio playtested** |
| Relationships & Family (8 NPCs, memories, dating, marriage, family) | **Implemented** | CLI Compiled + Unit Tested — **Not yet Studio playtested** |
| **World Geography & Terrain (`WorldService.luau`)** | **Basic / Flat Prototype** | Needs major evolution: currently flat `Y = 0` plane (`DistrictGround`), blocky placeholder civic boxes, no hills/bay/bridges/tunnels/interiors |
| **Vehicles, Traffic & Public Transport** | **Partial (Basic Spawner)** | Spawnable plot vehicles exist; lacks realistic suspension/handling, AI traffic lanes, buses/rail, airports, ports |
| **Building Interiors & Walkable City** | **Minimal** | Basic hollow starter boxes only; lacks multi-room interiors, doors, elevators, underground garages |
| **Government, Emergency Services & Infrastructure** | **Planned / Missing** | Police/medical/fire exist as shift-based Careers only; no physical stations, dispatch, or civic justice loop yet |

---

## 3. Known Bugs, Gaps & Technical Risks

1. **Flat World Architecture (`WorldService.luau`):** Current world sits on a single flat `Y = 0` slab with simple rectangular roads. Transitioning to coastal bay + hills + elevated roads must preserve existing player plot offsets (`PlotService`) and housing spawn coordinates (`HousingCatalog`) without breaking placed player structures.
2. **Architectural Detail Gap:** Current procedural civic buildings (`OakviewStarterApartments`, `AveronCentralBank`, `AveronStockExchange`) are simple 4-wall neon-trimmed boxes. Upgrading them to realistic multi-storey glazed towers with podiums, lobbies, and interiors requires a dedicated modular `ArchitectureBuilder` library.
3. **Unverified Prompt 3 Runtime:** Prompt 3 (`feat/averon-prompt-3` @ `61629ed`) has passed all 69-file compilation, 30 unit tests, and Rojo build checks, but has **not yet been playtested in Roblox Studio** for UI overflow on mobile screens or live 15s ASX refresh ergonomics.
4. **Vehicle Physics & Sloped Roads:** Basic `VehicleSeat` chassis can snag on sharp ramp seams; all future sloped roads, bridges, and garage ramps must use smooth segmented grades (`≤ 10°`), seamless wedge transitions, and tuned suspension.
5. **StreamingEnabled & Distant Landmarks:** With `StreamingEnabled = true`, distant skyline silhouettes and bridges can pop out unless tagged with `ModelStreamingMode = Enum.ModelStreamingMode.Persistent` (reserved strictly for low-part macro landmarks/skyline shells) while detailed interiors stay `Atomic`/`Default`.
6. **DataStore Payload Growth:** Current Schema v8 save is ~10–21 KB (0.5% of 4 MB limit). Future world/property/interior furniture expansion must keep per-home item caps and ring buffers strict.

---

## 4. Mandatory Systems to Preserve (Never Rewrite or Break)

- **DataStore Namespace & Key Format:** `BillionaireEmpire_PlayerData_v1` with prefix `BE_PLAYER_` and `_loadFailed` / schema-downgrade protection in `PlayerDataService.luau`.
- **Non-Destructive Migration Chain:** `PlayerDataMigration.luau` (`v1..v7 → v8` and future `v9+`), always tested via `luau tests/run_tests.luau`.
- **Server-Authoritative Economy & Security:** `EconomyService.luau` + `SecurityService.luau` rate limits, finite-number checks, atomic bank/cash debits, and provider-callback architecture (`SetPlotMetaProvider`, `SetWorldModifierProvider`, `SetPortfolioValuationProvider`, `SetBusinessOpsProvider`).
- **Monetisation Guardrail:** All 5 `MonetisationCatalog` IDs strictly `0` until explicit owner approval; zero real-money trading or gambling.
- **All Working Gameplay Domains:** Businesses, Plot Construction, Employees, Customers, Housing/Hardship, Careers/Hustles, ASX Stock Exchange, Business Ops, Relationships/Family, Quests, Prestige, Smartphone UI, and Rojo live sync.

---

## 5. System Dependency Map (Next-Gen World & Simulation)

```mermaid
flowchart TD
    T["1. Terrain, Elevation & Coastal Bay Foundation"] --> R["2. Multi-Level Roads, Bridges, Tunnels & Retaining Walls"]
    R --> A["3. Realistic Architecture, Skyline & Walkable Interiors"]
    A --> L["4. Lighting, Atmosphere, Weather & Ambient Audio"]
    R --> V["5. Realistic Vehicles, AI Traffic & Public Transport"]
    A --> N["6. Living NPC Routines & Interior Navigation"]
    V --> P["7. Airports, Railways, Marina & International Travel"]
    A --> G["8. Government, Emergency Services & Civic Infrastructure"]
    N --> M["9. Multiplayer Co-Op, Shared Homes & World Economy"]
    T -. "Preserves Plot & Home Anchors" .-> E["Existing Schema v8 Core Services"]
```

---

## 6. Recommended Phased Development Plan (Non-Destructive)

1. **Stage 0 — Studio Verification of Prompt 3 (Immediate):** Playtest `feat/averon-prompt-3` in Roblox Studio, fix any UI/layout/runtime issues, and merge into `main`.
2. **Stage 1 — Coastal Bay, Terrain & Elevation Foundation:** Introduce Roblox smooth `Terrain` + sculpted elevation zones (Waterfront Bay, Downtown Terrace, Midtown Hills, Mountain Horizon), retaining walls, and safe elevation anchoring that keeps all existing player plots (`PlotService`) and housing spawns (`HousingCatalog`) seamlessly grounded.
3. **Stage 2 — Multi-Level Road Network & Bridges:** Build curved boulevards, sloped arterial ramps (`≤ 10°`), elevated flyovers, suspension/truss bay bridges, pedestrian skybridges, tunnels/underpasses, and underground parking entrances.
4. **Stage 3 — Realistic Architecture, Skyline & Walkable Interiors:** Create a modular `ArchitectureBuilder` for detailed glazed towers, flagship landmarks (curved twin towers, ASX tower, Central Bank, Oakview Apartments with furnished walk-in units, Central Plaza), and `Future` lighting + golden-hour `Atmosphere` + weather effects.
5. **Stage 4 — Vehicles, AI Traffic & Public Transport:** Upgrade vehicle handling/interiors/lights, add lightweight spline-driven AI traffic cars and city buses/elevated rail, plus marina/harbor and airport transport hubs.
6. **Stage 5 — Living NPCs, Civic Services & Multiplayer Expansion:** Expand NPC routines across interiors/plazas, add physical Police/Hospital/Fire civic hubs and age-appropriate justice/emergency gameplay, and deepen multiplayer co-op businesses & shared properties.
7. **Stage 6 — Performance, Mobile/Console Polish & Release Prep:** StreamingEnabled LOD audit, mobile UI pass, memory/network profiling, and owner-approved release readiness.

---

## 7. Verification Separation Protocol

Every future milestone will report all 5 layers separately and honestly:
1. **Static Code Checks:** `luau-compile` across 100% of `.luau` files + zero circular requires + `AudioController`/remote reference checks.
2. **Automated Tests:** `luau tests/run_tests.luau` (currently **30/30 passing**).
3. **Rojo Build Checks:** `rojo build -o build/billionaire-empire.rbxl` (currently **181 KB, passing**).
4. **Roblox Studio Gameplay Tests:** Live Play Solo on owner's Mac via Rojo — **never claimed passed until actually executed in Studio**.
5. **Performance Tests:** Frame rate, part count, StreamingEnabled pop-in, and DataStore payload size checks on PC & mobile emulator.
