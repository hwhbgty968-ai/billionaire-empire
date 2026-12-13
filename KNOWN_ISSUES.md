# KNOWN ISSUES & LIMITATIONS — BILLIONAIRE EMPIRE

**Last Updated:** 2026-12-13 (Phase 1)

## Current Limitations (Tracked for Upcoming Phases)
1. **No Live Roblox Studio Runtime in VM:** All Luau files are bytecode-compiled (`luau-compile`), unit-tested (`luau`), and packaged into a valid `.rbxl` via `rojo build`, but visual 3D rendering and Roblox Studio Play Solo interaction have not yet been executed in a GUI Roblox Studio client.
2. **Structure-to-Structure Overlap Check Not Yet Enforced in `BuildingService`:** `GridMath.BoxesOverlap` is implemented and unit-tested, and `BuildingService` enforces strict plot boundary & height limits, but intentional overlap (such as furniture on marble floors or roofs on walls) is currently permitted until Phase 3 introduces surface-layer collision rules (`Floor` vs `Wall` vs `Prop` layers).
3. **Business Footprint Exclusion Zone:** Players can currently place decorative build items near or inside a business's reserved `SlotOffset` footprint. Phase 2/3 will add a formal business footprint reservation check so decorative props don't clip through business walls.
4. **Phases 2–8 Features Pending:** Employees, NPC Customers, additional 6 industries, 6 additional city districts, multiplayer visiting/partnerships, collectibles/vehicles, quests, prestige, world events, monetisation, and audio are scheduled in Phases 2–8 and intentionally omitted from the Phase 1 navigation bar so there are zero fake or unfinished buttons.

## Resolved Issues
- None yet (initial Phase 1 build passed all compilation, unit test, and Rojo build checks cleanly).
