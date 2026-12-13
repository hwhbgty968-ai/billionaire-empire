# KNOWN ISSUES & LIMITATIONS — BILLIONAIRE EMPIRE

**Last Updated:** 2026-12-13 (`1.0.0-rc1`)

## Known Limitations (Transparent Pre-Launch Record)
1. **GUI Roblox Studio Runtime Not Available in Headless Linux VM:** All 53 Luau files are bytecode-compiled (`luau-compile`), 22 automated unit/geometry/security tests pass via `luau`, and `rojo build` packages a valid 108 KB `.rbxl` file, but live 3D visual playtesting in Roblox Studio GUI still needs to be run by the owner before publishing.
2. **Placeholder Robux Asset IDs (`0`):** All 5 products in `src/shared/Config/MonetisationCatalog.luau` intentionally use `AssetId = 0` until the owner creates and approves real GamePasses & Developer Products in Roblox Creator Hub. `PurchaseService` guards against `AssetId <= 0` safely.
3. **Default Audio Asset IDs:** `AudioController.luau` uses standard Roblox library sound asset IDs; if Roblox audio privacy settings restrict any third-party sound ID on the owner's account, swap the 4 IDs in `SOUND_IDS` with owner-uploaded sounds.
4. **Partner Co-Building Permissions:** `SocialService.TogglePartner` and `SocialService.IsPartner` track permission-controlled partnerships per server, while `BuildingService` currently restricts plot editing strictly to the plot owner for maximum plot protection. Extending `BuildingService` to allow partner co-building is tracked for `v1.1`.

## Resolved Issues
- **[Resolved in Phase 2]** Business footprint exclusion zone added to `BuildingService.PlaceStructure` and `MoveStructure`.
- **[Resolved in Phase 3]** Dual Roblox Studio / standalone `luau` CLI require compatibility fixed in `BuildTemplates.luau`.
- **[Resolved in Phase 5]** Luau multi-return assignment syntax fixed in `EconomyService.luau`.
- **[Resolved in Phase 8]** Verified mathematically via unit test that all 11 business footprints fit inside `80x80` plots with zero pairwise overlap.
