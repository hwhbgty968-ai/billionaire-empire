# DEVELOPMENT ROADMAP — AVERON (10-PHASE MASTER PLAN)

**Baseline:** `BILLIONAIRE EMPIRE` `v1.0.0-rc1` (`main` @ `1eb6f81`, 53 Luau files, 22 unit tests, Rojo live sync verified)  
**Programme Structure:** 10 technical phases mapped across the 5-prompt development programme.

---

## Phase 1 — Existing Project Audit, Stabilisation & Foundation *(Current Stage — Prompt 1 Complete)*
- **Scope:** Full repository audit, Rojo live-sync verification on Mac, static runtime-pitfall fixes (`GothamMedium`, `ReplicatedStorage:WaitForChild("Shared")`, `LayoutOrder` UI fixes), and complete AVERON architecture/roadmap documentation.
- **Dependencies:** None (completed on baseline).
- **Complexity:** Low–Medium.
- **Completion Criteria:** All 9 planning documents aligned; 53/53 Luau compile pass; 22/22 unit tests pass; Rojo live sync verified; Owner approval obtained before Phase 2 code begins.

## Phase 2 — AVERON Identity, Core Open-World City & Smartphone Shell
- **Scope:**
  - Approve brand transition from `BILLIONAIRE EMPIRE` → `AVERON` (keeping existing systems working).
  - Refactor `WorldService` to `StreamingEnabled` connected city layout: Starter Residential Neighbourhood, Downtown/Financial District, Commercial District, Waterfront/Marina, Parks, and connected drivable road network.
  - Build the **Starter Experience**: `$1,000` Cash, Bank Account, modest **Starter Apartment**, and interactive **Smartphone UI** shell (Banking, GPS, Jobs, Property, Business, News, Camera, Settings) wrapping existing working panels.
  - Upgrade `PlayerDataService` to Schema `v7` with `UpdateAsync` session locking.
- **Dependencies:** Phase 1 approval.
- **Complexity:** High.
- **Risks:** Streaming pop-in on mobile; breaking existing plot/business coordinates during city refactor.
- **Completion Criteria:** New player spawns in Starter Apartment with `$1,000` + Smartphone; can walk/drive between at least 4 connected districts at ≥30 FPS; existing data migrates cleanly v6→v7.

## Phase 3 — Core Life Simulation (Housing, Careers, Side Hustles & Relationships)
- **Scope:**
  - `HousingService`: Renting, buying, mortgages, bills, maintenance, eviction notices, respectful temporary shelter/homelessness state, and guaranteed fair recovery jobs/grants (zero soft-locks).
  - `CareerService`: Launch first playable wave of traditional careers (Police, Healthcare, Chef, Mechanic, Taxi, Office) + side hustles (Deliveries, Car Washing, Photography, Freelancing) with applications, shifts, pay, and promotions; expand to full 18 careers + 9 side hustles iteratively.
  - `RelationshipService`: NPC & player friendships, persistent NPC memories, social interactions, consent-based proposals/marriages/weddings, shared households & fair property permissions, separation/divorce.
  - Character customisation & clothing shop basics.
- **Dependencies:** Phase 2 (City, Starter Apartment, Smartphone, Bank Account).
- **Complexity:** Very High.
- **Risks:** Tedious needs/bills loop if poorly tuned; permission edge cases on shared households.
- **Completion Criteria:** Player can work a career + side hustle simultaneously, pay rent/mortgage, recover cleanly from `$0` hardship, and progress a persistent NPC/player relationship with saved memories.

## Phase 4 — Expanded Business Simulation & Financial Economy (AVERON Stock Exchange)
- **Scope:**
  - Expand `BusinessService` to all 10 industries (adding Logistics & Energy), commercial premises rental/purchase, inventory & pricing controls, advertising, and fair resolvable business challenges (queues, complaints, stock shortages, inspections, VIPs, major contracts).
  - Upgrade `EconomyService` with Transfers, Savings, Loans, Interest, Taxes, Insurance, Inflation, and Economic Cycles.
  - Build `StockExchangeService` + Smartphone Stock App: listed fictional companies, financial reports, market & limit orders, portfolios, P&L, dividends, watchlists, charts, transaction history, and controlled player IPOs (100% fictional currency, transparent risk).
- **Dependencies:** Phase 2 & Phase 3 (Bank Account, Smartphone, Commercial Premises).
- **Complexity:** Very High.
- **Risks:** Market manipulation or stock order duplication exploits; runaway inflation.
- **Completion Criteria:** Server-authoritative order book passes anti-duplication & invariant unit tests; share prices react visibly to company reports & market events; all 10 business industries playable.

## Phase 5 — Three-Tier NPC Intelligence & Physical Interactions
- **Scope:**
  - `NPCService`: Level 1 (daily work/travel routines & contextual dialogue), Level 2 (business owners, rivals, managers, employees with persistent memories), Level 3 (3–5 standout story NPCs with branching dialogue, arcs & consequences); 8 personality dimensions; pooled nearby simulation.
  - `InteractionService`: Contextual physical interactions (carry/drop packages & objects, doors, sit, ladders, switches, machinery) with distance/ownership validation and PC/mobile/console prompts.
- **Dependencies:** Phase 2, Phase 3, Phase 4.
- **Complexity:** Very High.
- **Risks:** Server CPU spikes from NPC AI/pathfinding; physics fling exploits on carried objects.
- **Completion Criteria:** ≤25 active detailed NPCs per streaming region with smooth frame times; Level 2/3 NPCs recall prior player decisions across rejoins; carried objects cannot clip/fling players.

## Phase 6 — Vehicles, Public Transport, Sports, Boxing & Memberships
- **Scope:**
  - `VehicleService`: Rebuild `CollectionService` vehicles onto proper `HingeConstraint`/velocity driving physics (cars, motorcycles, boats, yachts, aircraft), dealerships, garages, customisation, GPS, doors/lights/indicators, plus automated City Bus/Train transit.
  - `MembershipService` & `SportsService`: Fitness gyms, Boxing (gym, coach, technique training, non-graphic amateur/pro tournaments, rankings, belts, managers, sponsorships), Football, Basketball, Tennis, Athletics, Swimming, Motorsport; optional in-game-currency club memberships.
- **Dependencies:** Phase 2 (Connected Roads, Waterfront, Airport) & Phase 3 (Economy/Smartphone).
- **Complexity:** High.
- **Risks:** Vehicle physics instability on mobile/laggy clients; boxing hit-registration desync.
- **Completion Criteria:** Smooth drivable cars on PC & mobile; working bus/train stops; complete amateur-to-champion Boxing progression loop with saved rankings and optional club memberships.

## Phase 7 — Multiplayer Cooperation, Joint Ventures & Fictional Justice
- **Scope:**
  - Expand `SocialService` & `BuildingService`: Partner co-building permissions, multiplayer businesses, player employees, joint property contracts, corporations, secure player-to-player trading, alliances & rivalries.
  - `JusticeService`: Age-appropriate police patrols, incident reports, witnesses/cameras, evidence vs. allegations, arrests, fines, court, legal representation, rehabilitation, prison routines, and 6 distinct reputation tracks (Public, Business, Criminal Record, Relationships, Employee Trust, Investor Confidence).
- **Dependencies:** Phase 3, Phase 4, Phase 5.
- **Complexity:** High.
- **Risks:** Trade duplication exploits; player griefing via false reports.
- **Completion Criteria:** 2+ player Local Server test confirms secure co-building, consent-based trading, and fair evidence-backed justice/rehabilitation with zero grief traps.

## Phase 8 — AVERON World Intelligence, News & Dynamic City Events
- **Scope:**
  - `WorldSimulationService`: Aggregated simulation linking business creation → jobs → district demand → property values → stock prices → tax/recession cycles.
  - `NewsService`: Smartphone News app generating headlines strictly from real in-world events (IPOs, championships, festivals, recessions, major openings).
  - Full dynamic Weather (rain, fog, clear, seasonal shifts) & District Audio ambience (`AudioController` v2).
- **Dependencies:** Phases 2–7.
- **Complexity:** High.
- **Risks:** Unstable economic feedback loops; noisy/spammy event interrupts.
- **Completion Criteria:** Verified causal chain (e.g., festival increases tourism → raises business demand → publishes real news headline → nudges related stock) without runaway inflation.

## Phase 9 — Quality, Security Audit, Performance & Cross-Platform Optimisation
- **Scope:**
  - Deep security audit (rate-limit fuzzing, anti-duplication, remote payload fuzzing, ownership/distance bypass tests).
  - Performance profiling in Roblox Studio MicroProfiler (mobile 60/30 FPS targets, memory caps, `StreamingEnabled` tuning, NPC pool stress test).
  - Full PC, Mobile (touch), Tablet, and Console (gamepad navigation) QA pass.
- **Dependencies:** Phases 2–8.
- **Complexity:** Medium–High.
- **Completion Criteria:** 0 critical/high security findings; all automated Luau tests + Studio Play Solo + 4-player Local Server + Mobile Emulator tests pass.

## Phase 10 — Release Preparation & Future AI/Ops Foundations
- **Scope:**
  - Onboarding polish, accessibility (text scaling, color contrast, audio captions), GamePass/Developer Product ID approval (strictly owner-approved, zero gambling), store icons/thumbnails, and DataStore backup/rollback playbooks.
  - Architectural hooks for the 10 long-term AI & Operations systems (AI Owner Dashboard, Automatic Update Planner, Live Events Director, Advanced Anti-Exploit, Community Voting, Expanding World, Business Tycoon AI, AI Support Assistant, Dynamic World Intelligence, Auto-Recovery) under strict **Observe → Analyse → Branch → Test → Owner-Approved Publish** governance.
- **Dependencies:** Phase 9 QA sign-off & explicit Owner release approval.
- **Completion Criteria:** Owner signs off on Studio RC build, approves live product IDs (if any), and explicitly authorizes Roblox publish.

---

## Reorganisation Note
The 10 phases above follow the prompt's sequence closely while placing **Fictional Justice** alongside **Multiplayer/Social** in Phase 7 (rather than Phase 3) because meaningful justice requires mature careers, businesses, NPCs, and reputation tracks first, and placing **Smartphone Shell** in Phase 2 so every subsequent system (Housing, Careers, Stocks, News, Relationships) plugs into one consistent UI from day one.
