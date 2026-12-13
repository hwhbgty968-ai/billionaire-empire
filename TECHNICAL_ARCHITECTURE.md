# TECHNICAL ARCHITECTURE — BILLIONAIRE EMPIRE

## 1. Guiding Principles
- **Server Authority:** All cash mutations, purchases, business founding/upgrading, structure placement/deletion, and undo/redo stacks are executed and validated exclusively on the server. Clients only render replicated `EconomySnapshot` state and send intent requests.
- **Zero External Asset Lock-in:** All Phase 1 structures, businesses, and world geometry are constructed procedurally via `StructureBuilder` and `WorldService`, ensuring immediate visual playability in Roblox Studio.
- **Rojo-First Modularity:** Strictly typed Luau (`--!strict`) organized into `src/shared` (`ReplicatedStorage/Shared`), `src/server` (`ServerScriptService/Server`), and `src/client` (`StarterPlayerScripts/Client`).

## 2. Directory Structure

```text
src/
├── shared/
│   ├── Config/       # GameConfig, BusinessCatalog, BuildCatalog, UpgradeCatalog
│   ├── Network/      # Remotes (centralized RemoteEvent / RemoteFunction registry)
│   ├── Types/        # DataTypes (PlayerData, EconomySnapshot, ActionResult)
│   └── Utils/        # Formatters, GridMath, Signal
├── server/
│   ├── init.server.luau
│   ├── Builders/     # StructureBuilder (procedural 3D models)
│   └── Services/     # SecurityService, PlayerDataService, EconomyService,
│                     # WorldService, PlotService, BusinessService, BuildingService
└── client/
    ├── init.client.luau
    ├── State/        # ClientState (reactive mirror of EconomySnapshot)
    ├── Controllers/  # BuildController (3D ghost preview, raycast, snap, tools)
    └── UI/           # Theme, HudView, UIManager, Panels/*
```

## 3. Server Services (Phase 1)

| Service | Responsibility |
|---|---|
| `SecurityService` | Per-player sliding-window rate limiting, finite-number & string validation, exploit violation tracking. |
| `PlayerDataService` | `DataStoreService` load/save with `SchemaVersion`, migration/sanitization pipeline, exponential-backoff retries, Studio offline fallback, autosave loop, and `BindToClose`. |
| `EconomyService` | Server-authoritative cash ledger, revenue/expense/profit/valuation/net-worth calculation, rank evaluation, `leaderstats` sync, empire upgrades, and `StateUpdated` replication. |
| `WorldService` | Procedural generation of the Starter District (boulevard, welcome plaza, SpawnLocation, streetlamps, 6 numbered `80x80` plots). |
| `PlotService` | Plot assignment, ownership attributes, pylon signage & border color updates, teleportation, and plot cleanup on leave. |
| `BusinessService` | Founding & upgrading businesses, refreshing 3D business models, and running the 1-second server-authoritative passive income loop. |
| `BuildingService` | Validated placement, moving, deletion (75% refund), server-side 30-step Undo/Redo (exploit-safe), favourites persistence, and plot structure restoration. |

## 4. Networking Contract (`Remotes.luau`)
- **Events:** `StateUpdated` (S→C), `ToastNotification` (S→C), `TeleportToPlot` (C→S), `ToggleFavourite` (C→S).
- **Functions (C→S):** `GetInitialState`, `FoundBusiness`, `UpgradeBusiness`, `BuyEmpireUpgrade`, `PlaceStructure`, `MoveStructure`, `DeleteStructure`, `UndoBuild`, `RedoBuild`.

## 5. Planned Service Extensions (Phases 2–6)
- `EmployeeService`, `CustomerService` (Phase 2)
- `CityService` / District Manager (Phase 3)
- `SocialService`, `CollectionService` (Phase 4)
- `QuestService`, `PrestigeService`, `EventService`, `LeaderboardService` (Phase 5)
- `PurchaseService` (Phase 6)
