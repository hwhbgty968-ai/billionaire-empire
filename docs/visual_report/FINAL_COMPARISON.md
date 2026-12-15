# AVERON FINAL VISUAL COMPARISON — `feat/averon-visual-rework`

**Branch:** `feat/averon-visual-rework` (`main` untouched; zero economy, staffing, save-data, or schema changes)  
**Roblox Studio Screenshots & FPS:** **NOT RUN** (this remote Linux VM cannot launch Roblox Studio; every item below is honestly marked `PARTIAL` pending real Studio screenshots from the 5 saved `F8` shots — never `MATCHED` without visual proof!)

---

## 23-Element Checklist vs. Target Concept Image

| # | Target Element | Status | Blunt Implementation & Gap Assessment |
| :---: | :--- | :---: | :--- |
| 1 | **Orange-pink sunset sky & low sun** | `PARTIAL` | Retuned `LightingPresets.GoldenHour` (`ClockTime = 17.35`, `Brightness = 3.45`, orange-peach horizon -> rose-pink sky, salmon clouds, `SunRays = 0.20`) and slowed `EventService` day-night step 15× (`0.002/s`). Pending Studio screenshot. |
| 2 | **Blue-lit glass towers** | `PARTIAL` | Added electric-blue vertical corner `Neon` LED rails, blue crown halos, glowing interior window bands & red aircraft warning beacons to towers. Procedural parts (no custom glass `MeshPart`s). |
| 3 | **AVERON billboard tower (left skyline)** | `PARTIAL` | Built `AveronBillboardTower` (`(-36, 0, -148)`, `142` studs tall) with glowing white `A / AVERON` `SurfaceGui` billboard & blue edge LEDs above the left flyover. Pending Studio framing check. |
| 4 | **Elevated road flyover (left midground)** | `PARTIAL` | Built `HeroSkylineFlyover` (`Z = -118, Y = 16`) with concrete piers, kerbs, guard rails, lane markings, lamps, lit underside, moving traffic & `8.79%` approaches. Pending Studio screenshot. |
| 5 | **Ambient aerial drones** | `PARTIAL` | Added 3 animated `SkylineDrone` models patrolling above the plaza & skyline with glowing blue nav LEDs (`AmbientDistrictService`). Procedural parts. |
| 6 | **Sleek black sports car (left road)** | `PARTIAL` | Added `HeroBlackSportsCar` (`(-58, 0, 5.8)`) with glossy black metallic finish, sculpted hood, glass canopy, rear spoiler, white LED DRLs & red tail bar. Multi-part assembly (not a sculpted `MeshPart`). |
| 7 | **Wet reflective dark asphalt (NO flat black slab)** | `PARTIAL` | Deleted the broken `WetAsphaltReflectiveGlaze` & `PlazaWetStoneSheen` `Glass` mirror slabs, lightened all avenues to `(50, 56, 66)` worn asphalt, added tyre-wear tracks, patches, and recessed puddles strictly below white markings. |
| 8 | **Crisp white zebra crossing (HERO foreground)** | `PARTIAL` | Raised zebra stripes (`6.2 x 1.9`), stop lines, lane arrows, solid edge lines & yellow tactile paving cleanly above asphalt & puddles (`Y = -0.04`); added crossings on `NorthSouthAvenue_0` too. |
| 9 | **Lit circular central plaza fountain** | `PARTIAL` | Built 2-tier `AveronShowpieceFountain` (`(-22, 0, 0)`) with electric-blue & white neon rings, 2 underwater `PointLight`s, 10 `ParticleEmitter` jets scaled `High = 206/s -> Med = 104/s -> Low = 48/s`, and spatial water sound. |
| 10 | **BUSINESS CENTRE colonnade building** | `PARTIAL` | Built `BusinessCentreColonnade` (`(4, 0, -23.5)`) behind the fountain with 7 marble pillars, warm-lit glass arcade & illuminated `BUSINESS CENTRE` fascia sign. |
| 11 | **SHOPPING DISTRICT purple/blue/pink neon** | `PARTIAL` | Built `ShoppingDistrictArcade` (`(34, 0, 12)`) on the right side of the plaza with purple, blue & pink neon bands, warm shop glass & glowing `SHOPPING DISTRICT` marquee. |
| 12 | **Outdoor cafe umbrellas, chairs & lights** | `PARTIAL` | Upgraded Cafe Terrace (`(22, 0, 13)`) with umbrellas, marble tables, bistro chairs, overhead glowing bistro string lights & coffee counter bar. |
| 13 | **Ambient pedestrians (varied outfits & crowd)** | `PARTIAL` | Expanded to 22 articulated varied-outfit pedestrians (16 walking sidewalk/plaza loops + 6 stationary visitors around fountain & cafe). Lightweight CFrame models, not full R15 animations. |
| 14 | **Clipped manicured hedges in stone planters** | `PARTIAL` | Marble-coped planters with two-tone `LeafyGrass` clipped hedges, flower clusters & pocket lawns. Boxy silhouette compared to sculpted foliage meshes. |
| 15 | **Warm glowing cylindrical bollards** | `PARTIAL` | Dark metallic cylindrical bollards with warm-amber `Neon` bands along sidewalk splines + foreground `HERO` & `PLAZA` trios. |
| 16 | **Modern slatted litter bin** | `PARTIAL` | Dark-metal vertical-slatted bins placed in foreground `HERO` (`-40.8`) and `PLAZA` (`-31.0`) trios + sidewalks. |
| 17 | **Wooden bench with warm glowing LED strip** | `PARTIAL` | Slatted cedar benches with steel frames & warm amber under-glow `Neon` strips in foreground `HERO`/`PLAZA` trios + 4 benches facing the fountain. |
| 18 | **Glass bus stop with lit vertical ad panel** | `PARTIAL` | Placed at `(-49, 0, -18.8)` left foreground of `HERO` with glowing vertical advert panel cycling 4 fictional AVERON brands every 8s. |
| 19 | **Modern street lamp posts** | `PARTIAL` | Evenly spaced along `LampSplines` with warm `SpotLight`s + dusk/night neon luminaires; disabled on `GFX: Low`. |
| 20 | **Uplit lush trees (4 species)** | `PARTIAL` | 4 species (`oak`, `cypress`, `flowering`, `maple`) with root flares, boughs & warm ground uplight rings. Still `PartType.Ball` canopy clusters rather than alpha leaf-card meshes. |
| 21 | **Large-format stone tile paving & borders** | `PARTIAL` | `12x12` Plaza mortar joints + granite borders + inset edge LEDs; `14`-stud Sidewalk joints; `20x20` paving joints on all 6 `PlotFloor` slabs. |
| 22 | **HUD (translucent dark glass, NO world overlap)** | `PARTIAL` | Replaced floating civic `BillboardGui`s (`AveronStockExchange`) with building-mounted `SurfaceGui` fascia signs (fixes P4 overlap) and refined dark-glass HUD translucency & thin strokes. |
| 23 | **AVERON Stock Exchange building** | `PARTIAL` | Preserved at `(0, 0, -152)` with building-mounted `AVERON STOCK EXCHANGE (ASX)` fascia sign that never collides with the top-center HUD pill. |

---

## Automated Verification & Budget Summary
- **Luau Compile (`luau-compile`):** **PASSED** (`83/83` files)
- **Unit Tests (`luau tests/run_tests.luau`):** **PASSED** (`42/42` passed, `0` failed)
- **Rojo Build (`rojo build`):** **PASSED** (`build/billionaire-empire.rbxl`)
- **Studio Play Solo Walkthrough / FPS / 5 Reference Screenshots:** **NOT RUN** (requires Roblox Studio on owner's Mac)
- **Total Runtime Static Part Estimate:** `~1,650–1,800` anchored parts (`0` external `MeshPart`s imported in remote VM; decorative foliage/markings/puddles have `CanCollide/CanTouch/CanQuery = false` and `CastShadow = false`).
- **Fountain Particle Budget:** `High = 206/s` (`10` emitters) · `Med = 104/s` (`6` emitters) · `Low = 48/s` (`5` emitters).
- **Dynamic Light Budget:** `~26` real `PointLight`/`SpotLight`s on `High`/`Med`, **`0` real lights on `Low`** (all emissive `Neon` remains lit).
- **Rollback (entire rework branch):** `git checkout feat/averon-visuals` (or `git reset --hard 421ad4e` to return to Phase 0).
