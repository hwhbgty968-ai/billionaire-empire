# DEVELOPMENT ROADMAP — BILLIONAIRE EMPIRE

## Phase 1: Core Foundation & Playable Vertical Slice (Completed)
- Rojo project structure & GitHub repository (`billionaire-empire`).
- Procedural Starter District world with 6 assignable player plots.
- `SecurityService`, `PlayerDataService` (DataStoreService + migrations + BindToClose), `EconomyService`.
- Starter Retail businesses (Corner Coffee Kiosk, Metro Mini-Mart) with 3D buildings & passive revenue.
- Construction system: 12 items, grid/fine snap, rotate, move, delete, undo/redo, favourites, searchable catalogue, mobile build toolbar.
- Core UI (`Home`, `Build`, `Businesses`, `Upgrades`, `Profile`) and HUD.

## Phase 2: Employees, NPC Customers & Deep Economy (In Progress Next)
- `EmployeeService`: 8 roles (Cashier, Assistant, Chef, Cleaner, Manager, Engineer, Security, Delivery Worker) with skills, salaries, productivity multipliers, hiring/firing/training, and visible NPC staff at businesses.
- `CustomerService`: Pooled/optimized NPC customers walking from the boulevard into player businesses, browsing, purchasing, reacting to business quality & satisfaction, and generating real transaction revenue.
- Expanded Business & Empire Upgrades, satisfaction rating, and `Employees` UI panel.

## Phase 3: All 8 Industries, Advanced Construction & City Expansion
- Expand `BusinessCatalog` across all 8 industries: Retail, Food & Restaurants, Entertainment, Technology, Real Estate, Transport, Hotels & Hospitality, Manufacturing.
- Advanced Construction: Building Templates (one-click starter shops/plazas), expanded furniture/decor/landscaping/branding catalogue, parking & signage.
- City Building: 7 unlockable districts (Starter, Commercial, Industrial, Entertainment, Luxury, Technology, International Business), landmarks, transport hubs, and interactive `City` world map UI.

## Phase 4: Multiplayer, Social, Collections & Luxury
- `SocialService`: Visit other players' plots, friend invitations, business tours, player profile inspection, city showcases, permission-controlled partnerships, and server-enforced plot protection.
- `CollectionService`: Vehicles, Trophies, Luxury Furniture, Outfits, Mansions, Pools, Gardens, Garages, Private Cinemas, Offices, Yachts, Jets, plus `Vehicles` and `Collections` UI panels.
- Live business competitions & showcases.

## Phase 5: Progression, Prestige, Events & World Systems
- `QuestService`: Quests, Achievements, Daily & Weekly Challenges, optional non-punishing Daily Rewards, and `Quests` UI panel.
- `PrestigeService`: Empire Reset with permanent prestige multipliers and Global Tycoon milestones.
- `EventService`: World Events (Festivals, Celebrity Visits, Tourism Booms, Customer Rushes, Exhibitions, Competitions, Seasonal Events), dynamic world market fluctuations, weather & day/night cycle, personal HQ, secret exploration areas, Photo Mode, and `LeaderboardService`.

## Phase 6: Fair Optional Monetisation
- `PurchaseService`: `MarketplaceService.ProcessReceipt` with idempotent receipt tracking, DataStore purchase ledger, configurable placeholder IDs for VIP cosmetics, Builder Packs, Cosmetic Collections, optional currency bundles, and convenience boosts, plus `Shop` UI panel.

## Phase 7: Visual Polish, Audio, Animations & Optimization
- Client `AudioController` (UI clicks, purchase chimes, level-up fanfares, ambient city audio).
- Smooth UI transitions, floating income popups, particle effects on upgrades & milestones.
- NPC pooling, LOD/streaming checks, and mobile/console control refinement.

## Phase 8: QA, Security Audit & Launch Preparation
- Full automated unit + integration test suite covering economy, security, persistence, and exploits.
- Rate-limit stress testing, DataStore failure simulation, and final launch checklist.
