# SYSTEM DEPENDENCY MAP — AVERON

**Last Updated:** 2026-12-13  
**Purpose:** Defines strict initialization order, inter-service dependencies, and critical-path blockers so zero circular `require()` deadlocks occur in Roblox Studio.

---

## 1. Layered Dependency Graph (Acyclic by Construction)

```mermaid
flowchart TD
    L0["Layer 0: Shared Configs, Types, Utils, Remotes"]
    L1["Layer 1: SecurityService & PlayerDataService"]
    L2["Layer 2: EconomyService & WorldService"]
    L3["Layer 3: HousingService, PlotService, CityService, MembershipService"]
    L4["Layer 4: CareerService, BusinessService, BuildingService, EmployeeService, VehicleService, InteractionService"]
    L5["Layer 5: NPCService (L1/L2/L3), RelationshipService, SportsService, StockExchangeService, JusticeService"]
    L6["Layer 6: WorldSimulationService, EventService, NewsService, SocialService"]
    L7["Layer 7: QuestService, PrestigeService, LeaderboardService, PurchaseService"]
    L8["Layer 8: Client Runtime (ClientState, SmartphoneUI, Controllers, HUD)"]

    L0 --> L1
    L1 --> L2
    L2 --> L3
    L3 --> L4
    L4 --> L5
    L5 --> L6
    L6 --> L7
    L0 --> L8
    L7 -. "Replicated Snapshots / Remotes" .-> L8
```

**Rule:** A service in Layer $N$ may only `require` services in Layers $< N$. Cross-layer callbacks (e.g., `EconomyService` querying `WorldSimulationService` modifiers) use **dependency-injected provider functions** (already proven in `EconomyService.SetPlotMetaProvider` and `EconomyService.SetWorldModifierProvider`) to guarantee zero circular `require()` cycles.

---

## 2. Critical-Path System Matrix

| System / Service | Priority | Hard Dependencies | Estimated Complexity | Key Risk | Measurable Completion Criteria |
|---|---|---|---|---|---|
| **DataStore v7+ & Session Lock** (`PlayerDataService`) | P0 (Critical) | `Remotes`, `DataTypes` | Medium | Cross-server duping / schema drift | Session lock tested across simulated double-join; v6→v7 migration lossless; 0 data corruption in unit tests |
| **Banking & Extended Economy** (`EconomyService`) | P0 (Critical) | `PlayerDataService`, `SecurityService` | Medium | Inflation / negative balance exploits | Cash + Bank Account + Transfers + Loans + Taxes + Bills all server-authoritative with invariant unit tests |
| **Streaming AVERON City** (`WorldService`) | P0 (Critical) | `DistrictCatalog`, `Lighting` | Very High | Mobile memory crash / low FPS | `StreamingEnabled` active; connected road network across districts; ≥30 FPS on mid-tier mobile |
| **Smartphone UI Shell** (`SmartphoneUI`) | P0 (Critical) | `ClientState`, `Theme`, `Remotes` | High | Cluttered UI / dead buttons | Responsive PC/mobile/console phone frame; every visible app icon opens a working app or clear "Locked/Unavailable" state |
| **Housing, Rent & Recovery** (`HousingService`) | P1 (High) | `PlayerDataService`, `EconomyService`, `WorldService` | High | Permanent homelessness soft-lock | New players start in Starter Apartment + $1,000; rent/bills/eviction/shelter/recovery loop verified with zero trap states |
| **Careers & Side Hustles** (`CareerService`) | P1 (High) | `PlayerDataService`, `EconomyService`, `SecurityService` | High | Repetitive grind / pay imbalance | At least 6 starter careers + 4 side hustles live in Phase 3, scaling to 18 careers + 9 side hustles; shifts, pay & promotions validated |
| **Business Expansion (10 Industries)** (`BusinessService`) | P1 (High) | `EconomyService`, `HousingService`, `EmployeeService` | High | Complex state sync / balance drift | 10 industries, premises rental/purchase, inventory, pricing, operational challenges resolvable fairly |
| **AVERON Stock Exchange** (`StockExchangeService`) | P1 (High) | `EconomyService`, `WorldSimulationService`, `NewsService` | High | Market manipulation / order-book exploits | Market & limit orders, portfolios, P&L, dividends, charts, news impact; 100% fictional currency, zero dupes |
| **3-Tier NPC Intelligence** (`NPCService`) | P1 (High) | `WorldService`, `RelationshipService`, `WorldSimulationService` | Very High | Server CPU / pathfinding lag | Pooled nearby detailed NPCs + simplified distant state; 8 personality axes; Level 2/3 memories persist across sessions |
| **Relationships & Family** (`RelationshipService`) | P2 (Medium) | `PlayerDataService`, `SocialService`, `HousingService`, `NPCService` | High | Permission disputes on shared property | Friendships, memories, consent-based marriage/weddings, shared household permissions, fair separation/divorce |
| **Vehicles & Public Transit** (`VehicleService`) | P2 (Medium) | `PlayerDataService`, `EconomyService`, `WorldService` | High | Unstable Roblox wheel physics | Smooth `HingeConstraint`/velocity driving on PC & mobile, dealerships, garages, lights/indicators/GPS, bus/train routes |
| **Sports, Boxing & Memberships** (`SportsService`, `MembershipService`) | P2 (Medium) | `PlayerDataService`, `EconomyService`, `LeaderboardService` | High | Hitbox latency / unfair combat | Non-graphic Boxing gym/coach/tournaments/belts + multi-sport activities; optional in-game-currency memberships |
| **Physical Interactions** (`InteractionService`) | P2 (Medium) | `SecurityService`, `HousingService`, `PlotService` | Medium | Teleport/carry fling exploits | Server distance & ownership validation for carry, drop, doors, sit, ladders, switches, machinery |
| **Justice & 6 Reputation Tracks** (`JusticeService`) | P3 (Medium) | `PlayerDataService`, `EconomyService`, `NPCService` | High | Griefing / unfair arrests | Distinction between allegations & evidence; proportionate fines/court/rehabilitation; 6 separate reputation scores |
| **World Intelligence & News** (`WorldSimulationService`, `NewsService`) | P2 (Medium) | `EconomyService`, `BusinessService`, `StockExchangeService`, `EventService` | High | Feedback loops causing runaway inflation | Real-event-only headlines on Smartphone News; bounded economic cycles (growth/recession/tourism) |
| **Future AI & Ops (10 Systems)** | P4 (Long-Term) | All Core Services | Very High | Governance / unintended live edits | Strictly Observe → Analyse → Branch → Test → Owner-Approved Publish only |
