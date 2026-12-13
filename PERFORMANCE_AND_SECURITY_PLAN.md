# PERFORMANCE & SECURITY PLAN — AVERON

**Last Updated:** 2026-12-13  
**Target Platforms:** PC, Mobile (iOS/Android), Tablet, Console (Xbox/PlayStation)

---

## 1. Performance Strategy

### A. Open-World Streaming & Memory Budget
- **Enable `Workspace.StreamingEnabled = true`** (`StreamingIntegrityMode = MinimumRadiusPause`, `StreamOutBehavior = Opportunistic`) when expanding into the multi-district AVERON city.
- **District Modularity:** Partition city districts into atomic `Model` chunks with simplified distant LOD landmarks so mobile clients stay under **400–600 MB** total memory.
- **Instance & Part Discipline:** Use `MeshParts` / welded architectural kits with `CanQuery = false` and `CanTouch = false` on purely decorative parts; avoid unnecessary `PointLight` shadows on streetlamps (`Shadows = false` for minor lights).

### B. NPC & Traffic Simulation Budgets
- **Three-Tier Simulation:**
  - Distant districts run **aggregated numerical simulation** on the server (0 3D instances).
  - Nearby districts pool **up to 20–25 active visual NPCs** per region using lightweight CFrame/waypoint stepping (avoiding dozens of heavy `Humanoid` physics states simultaneously).
  - Reserve Roblox `PathfindingService` strictly for short local obstacle avoidance with throttled recompute intervals (≥2s cooldown).
  - Never send per-NPC external AI API calls; reserve any optional AI dialogue strictly for selected Level 3 story characters with caching & rate limits.

### C. Network & UI Performance
- **Domain Delta Replication:** Split `StateUpdated` into domain channels (`Finance`, `Housing`, `Career`, `Stocks`, `Social`, `World`) so 1-second income ticks never re-serialize a player's entire structure or relationship table.
- **UI Optimization:** Reuse list rows where possible, avoid rebuilding large ScrollingFrames every 1-second tick when values haven't changed, and use `UISizeConstraint` + `ScrollingFrame` docks for mobile screens.

---

## 2. Security & Anti-Exploit Architecture

### A. Zero-Trust Server Authority
- Clients **never** supply prices, cash deltas, stock prices, salaries, ownership flags, or reputation scores.
- All monetary transfers, stock orders, property leases, and trades execute inside atomic server-side transactions with explicit balance/ownership re-checks before and after mutation.

### B. Remote Validation & Rate Limiting (`SecurityService`)
- Every `RemoteEvent` and `RemoteFunction` gates through:
  1. Per-player sliding-window rate limit (`CheckRateLimit`).
  2. Strict type, finite-number (`v == v`, `math.abs(v) ~= math.huge`), integer-bounds, and string-length validation.
  3. Ownership / permission verification (plot owner, apartment tenant, verified partner, business owner).
  4. Spatial distance verification (`(hrp.Position - targetPos).Magnitude <= maxInteractStuds`) for physical interactions, NPC conversations, ATM/shop kiosks, and vehicle entry.

### C. Anti-Duplication & Data Integrity
- **Session Locking:** `PlayerDataService` will upgrade to `UpdateAsync` session lock tokens so a player joining two servers cannot duplicate cash, vehicles, or shares.
- **Idempotent Monetisation:** `PurchaseService.ProcessReceipt` checks `ProcessedReceipts[PurchaseId]` before granting and only returns `PurchaseGranted` after DataStore save succeeds.
- **No Gambling / No Paid Randomness:** Stock Exchange, Sports, and Businesses use 100% fictional in-game currency; Robux products remain optional cosmetics/convenience only and strictly placeholder (`0`) until owner approval.

### D. Governance & Operational Safety
- Never commit secrets, tokens, or `.env` files to GitHub.
- Future AI/Ops systems operate strictly under **Observe → Analyse → Branch → Test → Owner-Approved Publish** with automated DataStore backup snapshots and rollback procedures.
