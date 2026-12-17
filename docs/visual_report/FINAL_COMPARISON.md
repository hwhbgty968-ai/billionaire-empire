# AVERON FINAL VISUAL COMPARISON — `feat/averon-visual-round2`

**Branch:** `feat/averon-visual-round2` (branched from `feat/averon-visual-rework` @ `ede4357`; `main` untouched at `052d648`; zero economy, staffing, save-data, or schema changes)  
**Roblox Studio Screenshots & FPS:** **NOT RUN** (this remote Linux VM cannot launch Roblox Studio; every item below is honestly marked `PARTIAL` pending real Studio screenshots from the 5 saved `F8` shots — never `MATCHED` without visual proof!)

---

## Round 2 Gap Closure Summary (G1–G7)

| Gap | Problem Reported in Round 2 Review | Round 2 Code Fix (`feat/averon-visual-round2`) | Status |
| :---: | :--- | :--- | :---: |
| **G1** | Flat bright midday lighting; streetlamps & windows didn't light on Frame 1 | Retuned `LightingPresets.GoldenHour` (`DefaultClockTime = 17.78`, `GeographicLatitude = 24.0`, `SunAngularSize = 26`, dramatic orange-pink sky/clouds, `Glare = 1.65`, `Haze = 4.20`). Added `DistrictAtmosphereBuilder.RefreshAll()` called *after* all builders finish in `WorldService.Init()`. | `PARTIAL` (Studio shot NOT RUN) |
| **G2** | HUD overlapped world signs (`LUXURY DISTRICT / Emerald Pavilion`, `SHOPPING`) | Replaced outer-district `MaxDistance = 350` floating `BillboardGui`s in `WorldService.luau` with 4-sided spire-mounted `SurfaceGui` plaques; compacted `TopHudBar` (`50px` @ `Y=6`) and `WorldEventBanner` (`20px` @ `Y=60`, max `310px` wide). | `PARTIAL` (Studio shot NOT RUN) |
| **G3** | Oversized flat `PEDESTRIAN CROSSING` plank blocking HERO view | Shrank `RoadSign` (`SignPole = 0.16x6.4`, `SignBoard = 1.45x1.15`) and repositioned crossing sign in `StreetFurnitureConfig.luau` to `(-53.5, 0, 15.2)` clear of `HERO` sightline. | `PARTIAL` (Studio shot NOT RUN) |
| **G4** | Stiff clumping pedestrians; some standing on the crossing | Added shoulder/hip limb-swing animation, crosswalk-curb waiting on green traffic lights (briskly finishing if already mid-crossing so zero walkers stall in traffic), 4 seated bench visitors, and 4 well-spaced (`>= 3.5` studs) chatting visitors. | `PARTIAL` (Studio shot NOT RUN) |
| **G5** | Fountain, towers, flyover, black sports car & drones visibility / framing | Tagged hero architecture with `StreamingTags.HeroLandmark`, disabled `CanTouch/CanQuery` & `CastShadow` on non-colliding trims/neon, added Photo Mode `Golden / Day / Dusk / Night` TOD buttons in `UIManager.luau`. | `PARTIAL` (Studio shot NOT RUN) |
| **G6** | Flat green grass & empty grey plaza space on East/SE flank | Switched `DistrictGround` to textured `LeafyGrass`, `FountainWetReflectiveApron` to reflective `Marble` (`0.48`), added 2 marble seating walls with warm LED under-lip, 4 flower-bed planters & 2 extra uplit trees (`maple`, `oak`). | `PARTIAL` (Studio shot NOT RUN) |
| **G7** | Road/paving looked dry because `Enum.Material.Asphalt` ignores `Reflectance` | Switched `StarterBoulevard`, `GrandAvenueExtension` & `NorthSouthAvenue_*` to glossy wet `SmoothPlastic` (`Reflectance = 0.42`) and `Sidewalk` / `CivicPlazaBase` to wet `Marble` (`Reflectance = 0.26`). | `PARTIAL` (Studio shot NOT RUN) |

---

## 23-Element Checklist vs. Target Concept Image

| # | Target Element | Status | Blunt Implementation & Gap Assessment |
| :---: | :--- | :---: | :--- |
| 1 | **Orange-pink sunset sky & low sun** | `PARTIAL` | `DefaultClockTime = 17.78`, `GeographicLatitude = 24.0`, `SunAngularSize = 26`, orange-pink `Atmosphere` (`Glare = 1.65`, `Haze = 4.20`) & salmon `Clouds`; `RefreshAll()` runs post-build. Pending Studio screenshot. |
| 2 | **Blue-lit glass towers** | `PARTIAL` | Electric-blue vertical corner `Neon` LED rails, blue crown halos, glowing window bands & red beacons, all tagged `HeroLandmark`. Procedural parts (no custom glass `MeshPart`s). |
| 3 | **AVERON billboard tower (left skyline)** | `PARTIAL` | `AveronBillboardTower` (`(-36, 0, -148)`, `142` studs tall) with glowing white `A / AVERON` `SurfaceGui` billboard & blue edge LEDs above the left flyover. Pending Studio framing check. |
| 4 | **Elevated road flyover (left midground)** | `PARTIAL` | `HeroSkylineFlyover` (`Z = -118, Y = 16`) with concrete piers, kerbs, guard rails, lane markings, lamps, lit underside, moving traffic & `8.79%` approaches. Pending Studio screenshot. |
| 5 | **Ambient aerial drones** | `PARTIAL` | 3 animated `SkylineDrone` models patrolling above plaza & skyline (`AveronAmbientCrowd` tier `"Med"`, hidden on `GFX: Low`). Procedural parts. |
| 6 | **Sleek black sports car (left road)** | `PARTIAL` | `HeroBlackSportsCar` (`(-58, 0, 5.8)`) with glossy black metallic finish, sculpted hood, glass canopy, rear spoiler, white LED DRLs & red tail bar. Multi-part assembly (not a sculpted `MeshPart`). |
| 7 | **Wet reflective dark asphalt** | `PARTIAL` | Switched avenues from matte `Asphalt` to dark glossy `SmoothPlastic` (`Reflectance = 0.42`) with tyre-wear tracks, patches & recessed puddles below white markings. Pending Studio reflection check. |
| 8 | **Crisp white zebra crossing (HERO foreground)** | `PARTIAL` | Raised zebra stripes (`6.2 x 1.9`), stop lines, lane arrows, solid edge lines & yellow tactile paving strictly above road/puddles (`Y = -0.04`). |
| 9 | **Lit circular central plaza fountain** | `PARTIAL` | 2-tier `AveronShowpieceFountain` (`(-22, 0, 0)`) on reflective `Marble` apron (`0.48`) with blue/white neon rings, 2 underwater `PointLight`s, 10 `ParticleEmitter` jets (`High = 206/s -> Med = 104/s -> Low = 48/s`) & water sound. |
| 10 | **BUSINESS CENTRE colonnade building** | `PARTIAL` | `BusinessCentreColonnade` (`(4, 0, -23.5)`) behind fountain with 7 marble pillars, warm-lit glass arcade & illuminated `BUSINESS CENTRE` fascia sign. |
| 11 | **SHOPPING DISTRICT purple/blue/pink neon** | `PARTIAL` | `ShoppingDistrictArcade` (`(34, 0, 12)`) on right side of plaza with purple, blue & pink neon bands, warm shop glass & glowing `SHOPPING DISTRICT` marquee. |
| 12 | **Outdoor cafe umbrellas, chairs & lights** | `PARTIAL` | Cafe Terrace (`(22, 0, 13)`) with umbrellas, marble tables, bistro chairs, overhead glowing bistro string lights & coffee counter bar. |
| 13 | **Ambient pedestrians (varied outfits & crowd)** | `PARTIAL` | 24 articulated pedestrians (16 animated limb-swinging walkers with crosswalk-curb waiting + 4 seated bench visitors + 4 well-spaced chatting visitors), scaled cleanly via `GFX: High/Med/Low`. Not full R15 rigs. |
| 14 | **Clipped manicured hedges in stone planters** | `PARTIAL` | Marble-coped planters with two-tone `LeafyGrass` hedges, 4 added flower-bed planters & 2 LED-lit marble seating walls. Boxy silhouette vs. sculpted foliage meshes. |
| 15 | **Warm glowing cylindrical bollards** | `PARTIAL` | Dark metallic cylindrical bollards with warm-amber `Neon` bands along sidewalk splines + foreground `HERO` & `PLAZA` trios. |
| 16 | **Modern slatted litter bin** | `PARTIAL` | Dark-metal vertical-slatted bins placed in foreground `HERO` (`-40.8`) and `PLAZA` (`-31.0`) trios + sidewalks. |
| 17 | **Wooden bench with warm glowing LED strip** | `PARTIAL` | Slatted cedar benches with steel frames & warm amber under-glow `Neon` strips in foreground `HERO`/`PLAZA` trios + 4 fountain benches with seated visitors. |
| 18 | **Glass bus stop with lit vertical ad panel** | `PARTIAL` | Placed at `(-49, 0, -18.8)` left foreground of `HERO` with glowing vertical advert panel cycling 4 fictional AVERON brands every 8s. |
| 19 | **Modern street lamp posts** | `PARTIAL` | Evenly spaced along `LampSplines` with warm `SpotLight`s + dusk/night neon luminaires; lit on Frame 1 via `RefreshAll()` and disabled on `GFX: Low`. |
| 20 | **Uplit lush trees (4 species)** | `PARTIAL` | 4 species (`oak`, `cypress`, `flowering`, `maple`) + 2 extra East/SE plaza feature trees with root flares, boughs & warm uplight rings. Still `PartType.Ball` canopy clusters rather than alpha leaf-card meshes. |
| 21 | **Large-format stone tile paving & borders** | `PARTIAL` | Wet `Marble` (`Reflectance = 0.26`) `12x12` Plaza mortar joints + granite borders + inset edge LEDs; `14`-stud Sidewalk joints; `20x20` paving joints on all 6 `PlotFloor` slabs. |
| 22 | **HUD (translucent dark glass, NO world overlap)** | `PARTIAL` | Compacted `TopHudBar` (`50px`) & `WorldEventBanner` (`20px`); replaced all outer-district `BillboardGui`s with spire-mounted `SurfaceGui`s; added Photo Mode `Golden / Day / Dusk / Night` buttons. |
| 23 | **AVERON Stock Exchange building** | `PARTIAL` | Preserved at `(0, 0, -152)` with building-mounted `AVERON STOCK EXCHANGE (ASX)` fascia sign that never collides with the top-center HUD pill. |

---

## Automated Verification & Budget Summary
- **Luau Compile (`luau-compile`):** **PASSED** (`83/83` files)
- **Unit Tests (`luau tests/run_tests.luau`):** **PASSED** (`42/42` passed, `0` failed)
- **Rojo Build (`rojo build`):** **PASSED** (`build/billionaire-empire.rbxl`, `267 KB`)
- **Studio Play Solo Walkthrough / FPS / 5 Reference Screenshots:** **NOT RUN** (requires Roblox Studio on owner's Mac)
- **Total Runtime Static Part Estimate:** `~1,720–1,860` anchored parts (`0` external `MeshPart`s imported in remote VM; decorative foliage, markings, trims, neon, steam grates & crowd limbs have `CanCollide/CanTouch/CanQuery = false`).
- **Particle Budget:** Fountain (`10` emitters: `High = 206/s -> Med = 104/s -> Low = 48/s`) + `2` subtle street steam vents (`10/s` total, disabled on `Low`).
- **Dynamic Light Budget:** `~26` real `PointLight`/`SpotLight`s on `High`/`Med`, **`0` real lights on `Low`** (all emissive `Neon` remains lit).
- **Audio:** `SoundGroup` (`AveronAmbientSoundGroup`, `Volume = 0.45`) with 2 spatial ambient emitters (boulevard traffic hum + plaza cafe murmur) plus existing fountain water rolloff.
- **Rollback Steps:**
  - Roll back Phases D+E+F only: `git reset --hard d917eb5`
  - Roll back all of Round 2: `git checkout feat/averon-visual-rework`
