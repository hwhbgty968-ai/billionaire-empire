# AVERON ASSET LOG

Every external free Roblox Toolbox / Creator Store mesh, model, texture, or audio asset inserted into AVERON MUST be logged here before committing.

**Hard Rules:**
- **FREE assets only** with a licence permitting commercial Roblox experience use.
- **Never spend Robux.**
- **Every model MUST pass [ASSET_IMPORT_CHECKLIST.md](./ASSET_IMPORT_CHECKLIST.md)** (all third-party scripts stripped, zero backdoors/require(id) loaders).

| Date | Asset Name | Category | Creator | Roblox Asset ID | Licence | Script Scan | Used In |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 2026-12-14 | `GlowingBollard`, `GlowingWoodenBench`, `SlattedLitterBin`, `BusStopShelter`, `DigitalInfoKiosk`, `BikeRack`, `FireHydrant`, `RoadSign` | `street_furniture` (Procedural Luau Assemblies — zero external Toolbox meshes imported in remote VM) | AVERON (Original) | N/A (Procedural) | Original Project Code | N/A (First-party) | `DistrictPlazaAndRoadsBuilder.luau` / `StreetFurnitureConfig.luau` |
| 2026-12-14 | `AveronShowpieceFountain`, `Tree_oak`, `Tree_cypress`, `Tree_flowering`, `Tree_maple`, `PlanterHedge` | `vegetation` & `props` (Procedural Luau Assemblies — zero external Toolbox meshes imported in remote VM) | AVERON (Original) | N/A (Procedural) | Original Project Code | N/A (First-party) | `DistrictPlazaAndRoadsBuilder.luau` / `PlazaLandscapeConfig.luau` |
| 2026-12-14 | `FountainWaterAmbience` | `audio` (Roblox Creator Store free ambient water loop) | Roblox Official Audio | `rbxassetid://9112854440` | Roblox Creator Store Free Licence | N/A (Audio only) | `DistrictPlazaAndRoadsBuilder.luau` |
| *(Optional Studio upgrade: swap any assembly above with a FREE, script-stripped Creator Store mesh and log its exact Asset ID + Creator here.)* | — | — | — | — | — | — | — |
