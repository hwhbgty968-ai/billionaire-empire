# AVERON TARGET VISUAL BREAKDOWN (`Prompt 1 of 10`)

**Target Reference:** Owner-supplied target concept screenshot (`Screenshot_2026-12-14_at_9.30.43_PM.png`)  
**Branch:** `feat/averon-visuals`  
**Legend:** `NOT STARTED` · `PARTIAL` · `MATCHED`

---

## Target Element Checklist (Drives Prompts 2–10)

| # | Target Element | Status | Current State (Prompt 1 Audit) | Target Prompt |
| :---: | :--- | :---: | :--- | :---: |
| 1 | **Orange-pink sunset sky & low sun** | `PARTIAL` *(Prompt 2 built — Studio screenshot pending)* | Upgraded `DistrictAtmosphereBuilder`: `ClockTime = 17.65`, `GeographicLatitude = 18.5`, orange-peach horizon fading to pink-violet sky, salmon-pink `Terrain.Clouds`, `SunAngularSize = 22`, dusk lights ON at `17.25` | Prompt 2 (Verify in Studio) |
| 2 | **Blue-lit glass towers (varied silhouettes, glowing vertical edges)** | `PARTIAL` | 9 procedural glass/mullion towers exist, but lack vertical blue LED architectural edge lighting, deeper window interior parallax, and denser skyline layering | Prompt 3 |
| 3 | **AVERON billboard tower (left skyline)** | `NOT STARTED` | No dedicated left-skyline monolith with large glowing white `"A / AVERON"` logo above the flyover | Prompt 3 |
| 4 | **Elevated road flyover (left midground)** | `PARTIAL` *(Prompt 3 built — Studio screenshot pending)* | Rebuilt as East-West `HeroSkylineFlyover` (`Z = -118`, `Y = 16.0`, framed directly into left midground of `HERO` shot) with concrete piers, kerbs, guard rails, lane markings, overhead lamps, warm underside LED strip, `8.79%` approaches, plus `Y = 5` Raised Promenade (`7.58%` ramps, `8.33%` sloped avenue), `Y = 12` Upper Hillside Terrace (`7.69%` 2-stage switchback ramp, 2 hillside buildings, tunnel portal), and `Y = 15` Pedestrian Skybridge | Prompt 3 (Verify in Studio) |
| 5 | **Ambient aerial drones / helicopters** | `NOT STARTED` | No airborne drones or helicopters in the skyline | Prompt 8 |
| 6 | **Black sports car (detailed mesh, headlights, reflections)** | `NOT STARTED` | Ambient cars are simple 7-part box primitives; no sleek low-poly/mesh black sports car with bright LED DRLs on the boulevard | Prompt 7 |
| 7 | **Wet reflective asphalt road** | `PARTIAL` *(Prompt 2 built — Studio screenshot pending)* | Added darkened charcoal asphalt base + `WetAsphaltReflectiveGlaze` (`Reflectance = 0.78`) + 8 organic `RainPuddle` sheets (`Reflectance = 0.92`) + `PlazaWetStoneSheen` | Prompt 2 & 5 (Verify in Studio) |
| 8 | **Zebra crossing (crisp white bars in foreground)** | `PARTIAL` | Zebra crossings exist at `X = +/-44`, but need wider spacing, sharper street-level alignment with the HERO camera, and wet wear detail | Prompt 5 |
| 9 | **Lit central plaza fountain (electric-blue uplighting, tall spray)** | `PARTIAL` | Tiered fountain exists at `(-22, 0, 0)` with `ParticleEmitter`, but lacks dramatic multi-tier electric-blue water jets, bright cyan-blue basin uplights, and wide circular coping | Prompt 6 |
| 10 | **Business Centre colonnade building (behind fountain)** | `NOT STARTED` | No curved/colonnaded `"BUSINESS CENTRE"` mid-rise with warm illuminated ground-floor windows directly behind the fountain | Prompt 3 & 6 |
| 11 | **Shopping District neon storefront (right midground)** | `NOT STARTED` | No glowing purple/violet `"SHOPPING DISTRICT"` neon facade and glass retail arcade on the right side of the plaza | Prompt 3 & 6 |
| 12 | **Outdoor cafe umbrellas & tables** | `PARTIAL` | Cafe terrace exists on the SE plaza with 3 umbrellas, needs higher visual polish, chairs, warm bistro string lights, and closer placement beside Shopping District | Prompt 6 |
| 13 | **Ambient pedestrians (varied outfits, standing/walking/chatting)** | `PARTIAL` | 12 simple 3-part CFrame walkers exist; need articulated R15/stylized silhouettes, varied outfits, idle/chatting clusters around the fountain & cafe | Prompt 8 |
| 14 | **Clipped manicured hedges (foreground right)** | `PARTIAL` | Basic rectangular green `Grass` planter blocks exist; need lush layered foliage texture/mesh hedges with stone coping | Prompt 6 & 7 |
| 15 | **Bollard lights (warm metallic cylinder bollards)** | `NOT STARTED` | No low metallic warm-glowing cylindrical bollard lights lining the foreground sidewalk and plaza edge | Prompt 5 & 6 |
| 16 | **Modern slatted litter bin (foreground right)** | `PARTIAL` | Simple cylinder trash bin exists; needs slatted dark-metal architectural bin beside the foreground bench | Prompt 5 |
| 17 | **Wooden bench with warm under-glow strip (foreground right)** | `PARTIAL` | Simple wood plank bench exists; needs slatted modern timber bench with steel legs and warm amber LED under-glow strip | Prompt 5 |
| 18 | **Glass bus stop with lit vertical ad panel (foreground left)** | `PARTIAL` | Glass bus shelter exists at `(-82, 0, -20.5)`, needs relocation/framing on the left sidewalk with bright glowing pink/blue vertical ad display panel | Prompt 5 |
| 19 | **Modern street lamp posts (warm downward glow)** | `PARTIAL` | Curved streetlamps exist along sidewalks, need refined proportions and warm sunset/dusk glow halos | Prompt 5 |
| 20 | **Uplit lush trees (canopy foliage with warm uplights)** | `PARTIAL` | 3 procedural ball-cluster tree species exist; need richer mesh/layered leaf canopies with warm ground uplights | Prompt 7 |
| 21 | **Stone tile plaza & sidewalk paving (subtle wet reflection)** | `PARTIAL` | Basic `Cobblestone`/`Concrete` slabs exist; need refined large-format stone tile pattern, kerbs, and subtle specular sheen | Prompt 5 & 6 |
| 22 | **HUD (floating dark-glass stat tiles with coloured left bars, market pill, Phone/Photo, slim bottom nav)** | `PARTIAL` -> **UPDATED IN PROMPT 1** | Restyled in Prompt 1 to match target (`CASH ON HAND` green bar, `PROFIT / SEC` blue bar, `NET WORTH` gold bar, `EMPIRE RANK` purple bar, centred market pill, Phone/Photo top-right, slim bottom nav, zero overlapping GFX button). Pending live Studio PC & Mobile verification (`Studio test NOT RUN`). | Prompt 1 (Verify in Studio) |
