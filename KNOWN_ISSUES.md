# KNOWN ISSUES & LIMITATIONS — BILLIONAIRE EMPIRE

**Last Updated:** 2026-12-13 (Phase 2)

## Current Limitations (Tracked for Upcoming Phases)
1. **No Live Roblox Studio Runtime in VM:** All Luau files are bytecode-compiled (`luau-compile`), unit-tested (`luau`), and packaged into a valid `.rbxl` via `rojo build`, but visual 3D rendering and Roblox Studio Play Solo interaction have not yet been executed in a GUI Roblox Studio client.
2. **Structure-to-Structure Surface Layering:** `BuildingService` enforces plot bounds, height limits, and business building footprint protection, while allowing structures to overlap each other intentionally (e.g., furniture on floors). Surface-layer collision rules (`Floor` vs `Wall` vs `Prop`) are planned for Phase 3.
3. **Phases 3–8 Features Pending:** Remaining 6 industries, building templates, 6 additional city districts, multiplayer visiting/partnerships, collectibles/vehicles, quests, prestige, world events, monetisation, and audio are scheduled in Phases 3–8 and omitted from navigation until fully implemented.

## Resolved Issues
- **[Resolved in Phase 2] Business Footprint Exclusion Zone:** `BuildingService.PlaceStructure` and `MoveStructure` now reject placements that overlap any owned business building's 3D footprint.
