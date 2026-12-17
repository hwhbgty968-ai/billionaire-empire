# KNOWN ISSUES, LIMITATIONS & TECHNICAL RISKS — AVERON

**Last Updated:** 2026-12-17 (Round 2 Visual Closure on `feat/averon-visual-round2`)

---

## 1. Confirmed Prompt 3 & Economy Issues (Audited on `feat/averon-prompt-3`, addressed in `feat/averon-economy-staffing`)
1. **Unconditional Business Revenue & Fast Payback (Fixed in `feat/averon-economy-staffing`):** `BusinessService.Init` previously paid `ProfitPerSec` every second with zero staff, stock consumption, or demand cap.
2. **Uncapped Multiplier Stacking (Fixed in `feat/averon-economy-staffing`):** `EconomyService.ComputeMetrics` previously multiplied 10+ multipliers without a cap; now capped at `2.50x` via `StaffingEngine.ComputeCappedMultiplier`.
3. **Optional Employees & Manager Exploit (Fixed in `feat/averon-economy-staffing`):** Managers no longer fill operational slots; manager bonus activates only with `>= 2` operational staff.
4. **ASX Dividend Flash-Buy & Upward Drift Bias (`StockExchangeService.luau`, addressed in `feat/averon-economy-staffing`):** Minimum holding checks added; verify live runtime balance during Studio playtesting.
5. **Unreserved Limit Sell Orders (`StockExchangeService.luau`):** Multiple limit sell orders can reference the same shares; overselling is safely blocked at fill time (no money minting), but unfillable orders remain in `LimitOrders` until cancelled.
6. **Roblox Studio Play Solo Not Run on Round 2 (`feat/averon-visual-round2`):** Automated CLI compile/unit/Rojo checks passed (`83/83` files, `42/42` tests, `267K` `.rbxl`), but interactive Studio runtime testing, High/Med/Low FPS profiling, and the 5 saved `F8` reference screenshots have **NOT** been captured yet on the owner's Mac.
7. **Procedural Primitives vs. Bespoke 3D Meshes (`feat/averon-visual-round2`):** Central District architecture, trees, pedestrians, and ambient vehicles still use procedural Roblox parts (`0` external `MeshPart`s imported) so the repo builds reproducibly via Rojo without unverified Toolbox assets; swapping in verified Creator Store / Blender `MeshPart`s + PBR `SurfaceAppearance` maps remains a future visual polish pass.
8. **Spatial Ambient Audio Asset IDs (`AmbientDistrictService.luau`):** The 2 ambient `Sound` emitters (`BoulevardTrafficEmitter`, `PlazaCafeMurmurEmitter`) use standard Roblox library IDs (`9112854440`, `9113420772`) which have not yet been auditioned in Roblox Studio on the owner's Mac.

## 2. Pre-Existing Technical Limitations (Out of Scope for Prompt 4)
- **Vehicle Physics (`CollectionService.luau`):** Static welded wheels on procedural vehicles (future transport phase).
- **Mobile Touch Build Raycasting (`BuildController.luau`):** Uses mouse location rather than touch-position confirmation.
- **Data-Only Luxury Collectibles (`CollectionService.luau`):** Grant valuation/bonuses without 3D estate/outfit spawning.
- **Partner Co-Building (`BuildingService.luau`):** Plot editing restricted strictly to plot owner.
- **Placeholder Robux IDs (`0`):** All 5 `MonetisationCatalog` IDs intentionally remain `0` until explicit owner approval.
