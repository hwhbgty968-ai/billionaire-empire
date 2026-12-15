# AVERON PHASE 0 WORLD & VISUAL AUDIT

**Branch:** `feat/averon-visual-rework` (branched from `feat/averon-visuals` @ `90cfdb7`; `main` untouched)  
**Audit Method:** Static codebase inspection + `luau-compile` + `luau tests/run_tests.luau` + `rojo build`  
**Roblox Studio Live Inspection:** **NOT RUN** (this remote Linux VM cannot launch Roblox Studio; live findings below incorporate the owner/Claude Play Solo observation)

---

## 1. How the World Is Built (100% Script-Generated Primitives)
- **Total Luau source files under `src/`:** `81` (`83` including test runners)
- **Hand-placed Workspace models in `default.project.json`:** `0` — the entire world is generated at runtime by `WorldService.Init()` calling:
  1. `DistrictAtmosphereBuilder.Init()`
  2. `DistrictElevationBuilder.Build(worldFolder)`
  3. `DistrictPlazaAndRoadsBuilder.Build(worldFolder)`
  4. `DistrictArchitectureBuilder.Build(worldFolder)`
- **Parts vs. MeshParts:**
  - `Part` / `WedgePart`: **100%** (~`1,150`–`1,350` static parts generated at runtime across `WorldService`, `DistrictElevationBuilder` (~166), `DistrictPlazaAndRoadsBuilder` (~741), and `DistrictArchitectureBuilder` (~280)).
  - `MeshPart` / `SpecialMesh`: **`0`** across all of `src/`.
- **Triangle estimate (static):** ~`14,000`–`22,000` tris (mostly 12-tri boxes + cylinders/spheres for trees & fountain; Studio microprofiler triangle count **NOT RUN**).
- **StreamingEnabled:** `true` in [default.project.json](../default.project.json) (`Workspace.StreamingEnabled = true`, `FilteringEnabled = true`).
- **Lighting defaults in `default.project.json`:** `Technology = ShadowMap`, `ClockTime = 14.0`, `GlobalShadows = true` (overridden at server startup by `DistrictAtmosphereBuilder.Init()` to `Technology = Future`, `ClockTime = 17.65`, `GeographicLatitude = 18.5`, `Atmosphere`, `Sky`, `Clouds`, `SunRays`, `Bloom`, `ColorCorrection`, `DepthOfField`).

---

## 2. Exact Root Causes of What Claude Saw in Studio (P1–P10)

### P1 — HUGE FLAT BLACK SLAB (Single Worst Defect)
Four exact scripts/parts cause the unbroken dark-blue/black slab:
1. **[DistrictPlazaAndRoadsBuilder.luau](../src/server/Builders/DistrictPlazaAndRoadsBuilder.luau) (`WetAsphaltReflectiveGlaze`, lines 1409–1419):** A `440 x 0.04 x 27.6` **`Material = Glass` (`Transparency = 0.62`, `Reflectance = 0.78`)** slab at `Y = -0.075` (top `-0.055`) sits **ABOVE** `StarterBoulevard` (`-0.10`), `TyreWearTrack` (`-0.09`), `AsphaltPatch` (`-0.088`), `RoadGutterStrip` (`-0.08`), `RoadManhole` (`-0.07`), `RoadSolidEdgeLine` (`-0.065`), `StopLine` (`-0.062`), and `LaneArrow` (`-0.062`). In Roblox's renderer, semi-transparent `Glass` with high `Reflectance` **obscures subsurface markings and reflects the dark night sky as an opaque flat black/navy mirror sheet**.
2. **[DistrictPlazaAndRoadsBuilder.luau](../src/server/Builders/DistrictPlazaAndRoadsBuilder.luau) (`PlazaWetStoneSheen`, lines 1447–1457):** A `74 x 0.03 x 50` **`Material = Glass` (`Transparency = 0.78`, `Reflectance = 0.55`)** sheet covers the entire `CivicPlazaBase` at `Y = 0.075`, turning the stone plaza into a flat dark mirror at night.
3. **[WorldService.luau](../src/server/Services/WorldService.luau) (`GrandAvenueExtension`, `NorthSouthAvenue_-180/0/180`, `ResidentialBoulevard`, lines 356–388):** Five giant dark-navy (`Color3.fromRGB(22, 30, 46)`) `Asphalt` slabs (`600x24`, three `20x440`, `360x18`) with **zero lane markings, zero kerbs, zero crossings, and zero texture break-up**.
4. **[WorldService.luau](../src/server/Services/WorldService.luau) (`StarterDistrictSpawn`, line 237):** Spawns players at `(0, 0.1, 0)` on the open center of the plaza (`22` studs East of the fountain, `32` studs away from the foreground bench/bollard/bin trio), leaving empty slab in the near foreground.

### P2 — PLAIN DARK NIGHT (Golden Hour Disappears in Seconds)
- **[EventService.luau](../src/server/Services/EventService.luau) (line 113):**
  ```lua
  Lighting.ClockTime = (Lighting.ClockTime + 0.03) % 24
  task.wait(1)
  ```
  Advancing `+0.03` hours every second (`1.8` in-game hours per real minute) pushes the server out of Golden Hour (`17.65`) into dark Night (`> 18.5`) in **under 30 seconds**, leaving the game in dark night for the next ~6 minutes! Combined with `LightingPresets.Night` (`Brightness = 0.55`, `OutdoorAmbient = (22, 30, 50)`), buildings collapse into unreadable black boxes.

### P4 — HUD Market/Festival Pill Overlaps `AVERON STOCK EXCHANGE (ASX)`
- **[WorldService.luau](../src/server/Services/WorldService.luau) (line 466):** Places `AveronStockExchange` at `(0, 0, -152)` directly North of spawn with a `BillboardGui` (`MaxDistance = 220`, `StudsOffset = (0, 4.5, 0)`), projecting directly behind the top-center HUD Market/Festival pill (`HudView.luau`, `Y = 78px`).

### P3, P5, P6, P7, P8, P9, P10 — Remaining Structural Gaps
- **P3 (Plaza/Fountain):** Fountain is at `(-22, 0, 0)` (off-axis from spawn `(0, 0, 0)`) and currently uses procedural cylinders + `ParticleEmitter`s; must be verified in `HERO` shot and freed from the `PlazaWetStoneSheen` glass cover.
- **P5 (No Life):** `AmbientDistrictService.luau` has only `12` simple 3-part CFrame walkers and `6` 7-part box cars (no sleek black sports car, no aerial drones, no birds, no café/fountain crowd).
- **P6 (Unreadable Buildings):** `DistrictArchitectureBuilder.luau` has 9 generic box towers; **none** of the 3 signature target buildings (`AVERON` billboard tower, colonnaded `BUSINESS CENTRE`, purple/blue neon `SHOPPING DISTRICT`) or blue vertical tower edge lights exist yet.
- **P7 (Sparse Foreground):** Foreground trio (`Bollard`, `SlattedLitterBin`, `GlowingWoodenBench`) is at `(-34..-26, 0, 17.5)` — aligned to `PLAZA` shot, not verified from `HERO` or spawn.
- **P8 (Elevation Invisible):** `HeroSkylineFlyover` (`Z = -118, Y = 16`) and `RaisedCivicPromenade_Y5` (`X = 166..218, Z = 34..90`) were added in Prompt 3 but have not been visually verified from `HERO` / `OVERLOOK` screenshots.
- **P9 (Lumpy Trees / Flat Grass):** Trees use `PartType.Ball` clusters (`LeafyGrass`), and `DistrictGround` (`720 x 4 x 540`) is a single flat `Grass` slab.
- **P10 (HUD Polish):** HUD has the right structure & accent bars, but needs thinner borders, cleaner translucency, and zero overlap with world signs.

---

## 3. Existing Camera Rig & Asset Pipeline Status
- **Reference Camera Rig (Phase 0.2):** Already implemented in [ReferenceCameraShots.luau](../src/shared/Config/ReferenceCameraShots.luau) & [ReferenceCameraRig.luau](../src/client/Controllers/ReferenceCameraRig.luau) (dev-only, server-gated to Studio/Owner, `F8` toggle, 5 saved shots: `HERO`, `PLAZA`, `OVERLOOK`, `NIGHT`, `MOBILE`).
- **Asset Pipeline (Phase 0.4):** Folder structure (`assets/{architecture,street_furniture,vegetation,vehicles,props}/`), [docs/ASSET_LOG.md](./ASSET_LOG.md), [docs/ASSET_IMPORT_CHECKLIST.md](./ASSET_IMPORT_CHECKLIST.md), and [StreamingTags.luau](../src/shared/Config/StreamingTags.luau) are in place.
- **Baseline Screenshots (`docs/visual_report/baseline/`):** **NOT RUN** (cannot launch Roblox Studio from this VM).
