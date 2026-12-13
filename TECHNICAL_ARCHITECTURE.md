# TECHNICAL ARCHITECTURE — AVERON (EVOLVED FROM BILLIONAIRE EMPIRE)

**Current Codebase Version:** `1.0.0-rc1` (Data Schema `v6`, 53 Luau files, 17 Server Services)  
**Target Architecture:** AVERON Modular Open-World Simulation (Data Schema `v7+`, 26 Server Services, Streaming City, Smartphone Client)  
**Last Updated:** 2026-12-13

---

## 1. Architectural Principles

1. **Strict Server Authority:** Clients never mutate cash, bank balances, stock holdings, property ownership, career ranks, relationship states, or criminal records. Every mutation flows through validated RemoteFunctions/RemoteEvents gated by `SecurityService`.
2. **Incremental Evolution (No Destructive Rewrite):** Existing `BILLIONAIRE EMPIRE` services remain operational while AVERON subsystems are layered in via clean service interfaces and versioned schema migrations (`v6 → v7 → v8...`).
3. **Domain-Partitioned State & Delta Replication:** To prevent hitting Roblox's 4MB DataStore key limit and network bandwidth caps as AVERON grows, `PlayerData` is organized into bounded domain sub-tables (Core Finance, Housing, Career, Relationships, Businesses, Portfolio, Vehicles, Reputation) and replicated via targeted domain snapshots rather than monolithic full-table broadcasts every second.
4. **Streaming-First Open World:** `Workspace.StreamingEnabled = true` with `Atomic` / `Opportunistic` model streaming, district LOD anchors, and client-side visual ambience so mobile and low-end devices stay within memory and frame-time budgets.
5. **Pooled & Tiered Simulation:** Distant NPCs and traffic simulate as lightweight aggregated state; only nearby entities instantiate full 3D models.

---

## 2. Current vs. Proposed Directory Layout

```text
src/
├── shared/                              -> ReplicatedStorage/Shared
│   ├── Config/                          # Catalogs: Game, Business, Build, District, Employee,
│   │                                    #   Career*, Housing*, Relationship*, Sports*, Membership*,
│   │                                    #   StockExchange*, Vehicle*, Justice*, News*, Monetisation
│   ├── Network/Remotes.luau             # Centralized RemoteEvent & RemoteFunction registry
│   ├── Types/DataTypes.luau             # Strict Luau types (Schema v6 -> v7+)
│   └── Utils/                           # Formatters, GridMath, Signal, ValidationUtils*
├── server/                              -> ServerScriptService/Server
│   ├── init.server.luau                 # Ordered service bootstrap & lifecycle orchestrator
│   ├── Builders/                        # StructureBuilder (existing), CityDistrictBuilder*, VehicleBuilder*
│   └── Services/                        # Existing (17) + New AVERON Services (9)
└── client/                              -> StarterPlayer/StarterPlayerScripts/Client
    ├── init.client.luau                 # WaitForChild("Shared") -> State -> Controllers -> UI
    ├── State/ClientState.luau           # Reactive domain state mirror
    ├── Controllers/                     # BuildController, AudioController, VehicleController*,
    │                                    #   InteractionController*, SmartphoneController*, AmbientController*
    └── UI/                              # Theme, HudView, UIManager, Smartphone/*, Panels/*
```
*(`*` indicates planned AVERON additions; existing files remain intact.)*

---

## 3. Complete Server Service Registry (Current 17 + Planned 9)

### Existing Services (Preserved & Evolved)
| Service | Current Role | AVERON Evolution |
|---|---|---|
| `SecurityService` | 24-action sliding-window rate limits, primitive validation, violation log | Add spatial distance checks, trade/order anti-duplication locks, anomaly telemetry |
| `PlayerDataService` | DataStore v1→v6 migrations, retries, autosave, `BindToClose`, Studio fallback | Add v7+ domain sub-tables, session locking (`UpdateAsync` lock token), rollback snapshots |
| `EconomyService` | Cash, revenue/expenses, payroll, net worth, 5 ranks, leaderstats | Add Bank Accounts, Transfers, Savings, Loans, Interest, Taxes, Insurance, Inflation hooks |
| `WorldService` | Procedural Starter Boulevard, 6 plots, 6 outer landmarks, Founders Vault | Evolve into streamed multi-district AVERON City loader + weather/season controller |
| `PlotService` | Assign/protect/teleport 6 player plots | Integrate with `HousingService` & commercial parcel leasing |
| `BusinessService` | 8 industries (11 businesses), Lv 1–10 upgrades, 1s income loop | Expand to 10 industries, rent/buy premises, inventory, pricing, operational challenges |
| `BuildingService` | Place/Move/Delete, 30-step Undo/Redo, templates, footprint guard | Extend to apartment/home interior decoration & partner co-build permissions |
| `EmployeeService` | 8 roles, Skill Lv 1–5, payroll, 3D staff NPCs | Connect to `NPCService` (Level 2 staff with schedules & absences) + player employees |
| `CustomerService` | Pooled CFrame NPC customers, satisfaction purchases, popups | Fold into `NPCService` Level 1/2 demand engine with queues, complaints & VIPs |
| `CityService` | 7 district unlocks & Fast Travel | Connect to `WorldSimulationService` district demand, tourism & transit stations |
| `CollectionService` | 5 vehicles + 11 luxury collectibles | Delegate drivable vehicles to `VehicleService`; spawn 3D luxury estates/outfits |
| `SocialService` | Server directory, plot tours, showcase likes, partner toggle | Extend to alliances, rivalries, joint business & property permission contracts |
| `QuestService` | 8 quests/achievements + non-punishing 20h Daily Gift | Add onboarding narrative arcs & dynamic daily city opportunities |
| `PrestigeService` | `$1M+` Empire Reset (+50% permanent multiplier) | Preserve as optional late-game legacy system (or opt-in corporate rebirth) |
| `EventService` | 6 rotating World Events, market index, Day/Night cycle | Connect directly to `WorldSimulationService`, `NewsService`, & `StockExchangeService` |
| `LeaderboardService` | `OrderedDataStore` Top Net Worth + Studio fallback | Add category boards (Boxing Rankings, Top Corporations, Community Reputation) |
| `PurchaseService` | Idempotent `ProcessReceipt`, GamePass verification, placeholder IDs (`0`) | Keep strictly optional, non-gambling, owner-approved only |

### New AVERON Core Services (Planned)
| Service | Primary Responsibility | Key Dependencies |
|---|---|---|
| `HousingService` | Starter apartments, renting, buying, mortgages, bills, maintenance, eviction, shelters & fair financial recovery | `PlayerDataService`, `EconomyService`, `SecurityService`, `WorldService` |
| `CareerService` | 18+ traditional careers & 9+ side hustles: applications, qualifications, skills, shifts, promotions, pay & reputation | `PlayerDataService`, `EconomyService`, `SecurityService`, `NPCService` |
| `RelationshipService` | NPC & player friendships, relationship memories, consent-based proposals/marriages/weddings, shared households, divorce | `PlayerDataService`, `SocialService`, `HousingService`, `NPCService` |
| `MembershipService` | In-game currency gym, sports, wellness, music & private club memberships (tiers, renewals, cancellations, perks) | `PlayerDataService`, `EconomyService`, `SecurityService` |
| `SportsService` | Boxing (gyms, coaches, technique, amateur/pro tournaments, rankings, belts, sponsorships) + Football, Basketball, Tennis, Athletics, Swimming, Motorsport | `PlayerDataService`, `EconomyService`, `MembershipService`, `LeaderboardService` |
| `StockExchangeService` | Listed companies, share prices, financial reports, market & limit order book, portfolios, dividends, fees, controlled player IPOs | `PlayerDataService`, `EconomyService`, `WorldSimulationService`, `NewsService`, `SecurityService` |
| `NPCService` | 3-tier NPC engine (Level 1 routines, Level 2 persistent business/rival NPCs, Level 3 story NPCs), 8 personality dimensions, pooled nearby simulation | `WorldService`, `WorldSimulationService`, `RelationshipService`, `BusinessService` |
| `VehicleService` | Proper `HingeConstraint`/velocity driving chassis, dealerships, garages, customisation, GPS, fuel/maintenance, doors/lights/indicators, public transit | `PlayerDataService`, `EconomyService`, `WorldService`, `SecurityService` |
| `WorldSimulationService` | **AVERON World Intelligence:** aggregated city demand, employment, inflation, recessions, tourism, district property values, cross-system event propagation | `EconomyService`, `BusinessService`, `CityService`, `EventService` |
| `NewsService` | Real-event-driven news feed (generated strictly from actual market moves, IPOs, festivals, sports championships, business milestones) delivered to Smartphone | `WorldSimulationService`, `StockExchangeService`, `SportsService`, `EventService` |
| `JusticeService` | Age-appropriate police patrols, incident reports, witnesses/cameras, evidence vs. allegations, arrests, fines, court, rehabilitation, 6 reputation tracks | `PlayerDataService`, `EconomyService`, `NPCService`, `SecurityService` |
| `InteractionService` | Server-validated contextual physical interactions (carry/drop, doors, sit, ladders, switches, machinery) with distance, ownership & anti-exploit checks | `SecurityService`, `PlotService`, `HousingService` |

---

## 4. Data Flow, Persistence & Versioning

1. **Client Intent → Server Validation → Authoritative Mutation → Replicated Delta:**
   - Client UI / Smartphone invokes `RemoteFunction` (for request/response actions) or `RemoteEvent` (for idempotent commands).
   - Server checks `SecurityService.CheckRateLimit` → validates types/ranges/ownership/distance → mutates `PlayerData` → marks dirty → pushes updated domain snapshot to client.
2. **Schema Versioning (`v6` → `v7+`):**
   - `PlayerDataService.MigrateAndValidate(raw)` upgrades older saves sequentially (`v1→v2→...→v6→v7`) without losing existing `BILLIONAIRE EMPIRE` progress unless the owner explicitly approves a clean AVERON launch wipe.
   - Session locking via `UpdateAsync` prevents dual-server duplication exploits.
   - Periodic autosave (120s) + `game:BindToClose` parallel flush + bounded transaction audit logs.
