# AVERON TARGET VISUAL BREAKDOWN — PHASE 0 BASELINE

**Target Reference:** Owner-supplied target concept screenshot  
**Branch:** `feat/averon-visual-rework`  
**Legend:** `NOT STARTED` · `PARTIAL` · `MATCHED` · `MISSING`  
*(Per Section 3 Step B/C/D: nothing is marked `MATCHED` without real Studio screenshots from the 5 saved camera shots.)*

| # | Target Element | Phase 0 Status | Harsh Baseline Reality (Studio / Audit) | Fix Phase |
| :---: | :--- | :---: | :--- | :---: |
| 1 | **Orange-pink sunset sky & low sun** | `NOT STARTED` | `EventService` advances `ClockTime` by `+0.03/s`, plunging the game into plain dark night within ~30s | Phase 2 |
| 2 | **Blue-lit glass towers (varied silhouettes, blue edge lights)** | `NOT STARTED` | 9 generic dark box towers; no blue vertical LED edge lighting, no stepped skyscraper, unreadable at night | Phase 4 |
| 3 | **AVERON billboard tower (left skyline)** | `NOT STARTED` | Does not exist | Phase 4 |
| 4 | **Elevated road flyover (left midground)** | `NOT STARTED` | Built in code at `Z = -118, Y = 16`, unverified in Studio `HERO` shot | Phase 5 |
| 5 | **Ambient aerial drones** | `NOT STARTED` | Does not exist | Phase 7 |
| 6 | **Sleek black sports car (left road)** | `NOT STARTED` | Only 7-part box cars exist; no sleek black sports car | Phase 7 |
| 7 | **Wet reflective dark asphalt (NO flat black slab)** | `NOT STARTED` | **BROKEN (P1):** `WetAsphaltReflectiveGlaze` (`Glass`, `Reflectance = 0.78`) hides all road markings and reads as a flat black mirror slab; outer avenues have zero markings | Phase 1 |
| 8 | **Crisp white zebra crossing (HERO foreground)** | `NOT STARTED` | Swallowed/obscured by `WetAsphaltReflectiveGlaze` glass sheet; unverified in Studio | Phase 1 |
| 9 | **Lit circular central plaza fountain (tall blue-white jets)** | `NOT STARTED` | Built in code at `(-22, 0, 0)`, unverified in Studio; obscured by `PlazaWetStoneSheen` glass slab | Phase 3 |
| 10 | **BUSINESS CENTRE colonnade building (behind fountain)** | `NOT STARTED` | Does not exist | Phase 4 |
| 11 | **SHOPPING DISTRICT purple/blue neon building (right)** | `NOT STARTED` | Does not exist | Phase 4 & 6 |
| 12 | **Outdoor cafe umbrellas, tables & chairs** | `NOT STARTED` | Basic 3-umbrella timber deck exists, no chairs/string lights/shopfront tie-in | Phase 6 |
| 13 | **Ambient pedestrians (varied outfits, walking & sitting)** | `NOT STARTED` | Only 12 rigid 3-part walkers; no crowds, no sitting/chatting | Phase 7 |
| 14 | **Clipped manicured hedges in stone planters** | `NOT STARTED` | Basic rectangular `LeafyGrass` blocks; unverified in Studio | Phase 3 |
| 15 | **Warm glowing cylindrical bollards (foreground & plaza)** | `NOT STARTED` | Placed in code, unverified in Studio `HERO`/`PLAZA` shots | Phase 1 |
| 16 | **Modern slatted litter bin (foreground right)** | `NOT STARTED` | Placed in code at `(-31, 0, 17.4)`, unverified in Studio | Phase 1 |
| 17 | **Wooden bench with warm glowing LED strip (foreground right)** | `NOT STARTED` | Placed in code at `(-26.2, 0, 18.0)`, unverified in Studio | Phase 1 |
| 18 | **Glass bus stop with lit vertical ad panel (foreground left)** | `NOT STARTED` | Placed in code at `(-49, 0, -18.8)`, unverified in Studio | Phase 1 |
| 19 | **Modern street lamp posts (even spacing, warm glow)** | `NOT STARTED` | Placed in code along `LampSplines`, unverified in Studio | Phase 1 & 2 |
| 20 | **Uplit lush trees (varied species, detailed trunks)** | `NOT STARTED` | Still `PartType.Ball` sphere clusters (lumpy silhouette); no `MeshPart` foliage | Phase 3 |
| 21 | **Large-format stone tile paving & borders** | `NOT STARTED` | Covered by `PlazaWetStoneSheen` glass slab (`Reflectance = 0.55`), reading as dark blank surface | Phase 1 |
| 22 | **HUD (translucent dark glass, thin borders, NO world sign overlap)** | `NOT STARTED` | **BROKEN (P4):** Top-center Market/Festival pill overlaps `AVERON STOCK EXCHANGE (ASX)` world `BillboardGui` | Phase 8 |
| 23 | **AVERON Stock Exchange building (readable, restyled)** | `NOT STARTED` | Plain box civic building at `(0, 0, -152)` whose sign collides with the HUD pill | Phase 4 & 8 |
