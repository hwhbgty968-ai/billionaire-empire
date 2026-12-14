# KNOWN ISSUES, LIMITATIONS & TECHNICAL RISKS — AVERON

**Last Updated:** 2026-12-14 (Phase 0 Audit of `feat/averon-prompt-3`)

---

## 1. Confirmed Prompt 3 & Economy Issues (Audited on `feat/averon-prompt-3`)
1. **Unconditional Business Revenue & Fast Payback (Being fixed in Phase 1):** `BusinessService.Init` pays `ProfitPerSec` every second with zero staff, stock consumption, or demand cap. Corner Coffee Kiosk repays `$250` in ~21–25 seconds.
2. **Uncapped Multiplier Stacking (Being fixed in Phase 1):** `EconomyService.ComputeMetrics` multiplies 10+ multipliers without a cap.
3. **Optional Employees & Manager Exploit (Being fixed in Phase 1):** Employees are not assigned to specific businesses and do not fill operational role slots; hiring Managers with zero operational staff boosts revenue unconditionally.
4. **ASX Dividend Flash-Buy & Upward Drift Bias (`StockExchangeService.luau`, being fixed in Phase 1):** Dividends pay on the exact tick without a minimum holding period; earnings reports and `EventService._marketIndex` (`0.95..1.20`) are biased upward.
5. **Unreserved Limit Sell Orders (`StockExchangeService.luau`):** Multiple limit sell orders can reference the same shares; overselling is safely blocked at fill time (no money minting), but unfillable orders remain in `LimitOrders` until cancelled.
6. **Roblox Studio Play Solo Not Run on Prompts 3, 4, or 5:** Automated CLI compile/unit/sim/Rojo checks passed (`76/76` files, `37/37` tests, `219K` `.rbxl`), but interactive Studio runtime testing, FPS profiling, and before/after screenshots have not yet been captured.
7. **Procedural Primitives vs. Bespoke 3D Meshes (`feat/averon-district-visuals`):** Central District architecture, trees, and ambient vehicles use clean procedural Roblox parts for Rojo reproducibility; future visual passes can swap in custom Blender/Creator Store `MeshParts` + PBR `SurfaceAppearance` maps and verified spatial audio IDs.

## 2. Pre-Existing Technical Limitations (Out of Scope for Prompt 4)
- **Vehicle Physics (`CollectionService.luau`):** Static welded wheels on procedural vehicles (future transport phase).
- **Mobile Touch Build Raycasting (`BuildController.luau`):** Uses mouse location rather than touch-position confirmation.
- **Data-Only Luxury Collectibles (`CollectionService.luau`):** Grant valuation/bonuses without 3D estate/outfit spawning.
- **Partner Co-Building (`BuildingService.luau`):** Plot editing restricted strictly to plot owner.
- **Placeholder Robux IDs (`0`):** All 5 `MonetisationCatalog` IDs intentionally remain `0` until explicit owner approval.
