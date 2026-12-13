# KNOWN ISSUES, LIMITATIONS & TECHNICAL RISKS — AVERON / BILLIONAIRE EMPIRE

**Last Updated:** 2026-12-13 (Prompt 1 of 5 — Master Planning Stage)  
**Baseline Commit:** `1eb6f81` (`main`, `v1.0.0-rc1`)

---

## 1. Existing Codebase Issues & Technical Risks
1. **Limited Live Studio Testing Coverage:** While the owner confirmed Play Solo boots cleanly (HUD, Businesses panel, Corner Coffee Kiosk Lv.2, and live Rojo sync verified), full interactive Studio QA across all 11 panels, 3D building placement, 2+ player Local Server, Mobile Emulator, and live DataStore save/rejoin has not yet been completed.
2. **Vehicle Physics Risk (`CollectionService.luau`):** Current procedural vehicles use `VehicleSeat` with statically welded `Cylinder` wheels, which will not spin on axles and will likely drive poorly or stall until replaced by a proper `VehicleService` with `HingeConstraint` / velocity chassis in Phase 6.
3. **Mobile Touch Build Raycasting (`BuildController.luau`):** Uses `UserInputService:GetMouseLocation()` for ghost placement; on touchscreens this should be upgraded to track touch `input.Position` plus a dedicated mobile "Place Here" confirmation button.
4. **Disconnected Outer City Districts (`WorldService.luau`):** The 6 expansion district plazas float outside the Starter Boulevard without connecting drivable roads (currently reached via Fast Travel). Phase 2 will replace this with a connected, `StreamingEnabled` open-world city.
5. **Data-Only Luxury Collectibles (`CollectionService.luau`):** Mansions, pools, gardens, garages, private cinemas, HQ offices, trophies, and outfits currently grant Net Worth & revenue bonuses without spawning 3D estates or equipping 3D avatar outfits.
6. **UI Full-Rebuild on 1-Second State Tick:** Several panels clear and rebuild child cards whenever `StateUpdated` fires every second; Phase 2/4 will migrate to domain-partitioned delta updates and in-place label updates to keep UI silky at 60 FPS.
7. **Partner Co-Building Not Enforced in `BuildingService`:** `SocialService` tracks partners, but `BuildingService` still restricts plot editing strictly to the owner (planned for Phase 7).
8. **Placeholder Robux IDs (`0`) & Unverified Public Audio IDs:** All 5 products in `MonetisationCatalog.luau` intentionally use `AssetId = 0` until owner approval; `AudioController.luau` uses 3 public Roblox sound IDs that should be replaced with verified/owner-uploaded audio assets.

## 2. Major AVERON Vision Gaps (Not Yet Implemented — Scheduled in Phases 2–10)
- No **AVERON Smartphone UI** (currently a 11-tab bottom dock + modal).
- No **Starter Apartment**, housing/rent/mortgage/bills/eviction/shelter recovery (`HousingService`).
- No **18 Careers & 9 Side Hustles** (`CareerService`).
- No **Relationships, Marriage, Weddings, Shared Households, or Family** (`RelationshipService`).
- No **Sports, Boxing Gyms/Tournaments, or Club Memberships** (`SportsService`, `MembershipService`).
- No **Bank Accounts, Loans, Taxes, Insurance, or AVERON Stock Exchange** (`StockExchangeService`).
- No **3-Tier NPC Intelligence** with 8 personality dimensions and persistent memories (`NPCService`).
- No **Contextual Physical Interactions** (`InteractionService`).
- No **Fictional Justice System & 6 Reputation Tracks** (`JusticeService`).
- No **World Intelligence & Real-Event News Feed** (`WorldSimulationService`, `NewsService`).

## 3. Previously Resolved Issues (Preserved in Baseline)
- **[Resolved]** Business footprint exclusion zone enforced in `BuildingService` (`f989d60`).
- **[Resolved]** Dual Roblox Studio / standalone `luau` require compatibility in `BuildTemplates.luau` (`58da107`).
- **[Resolved]** Deprecated `Enum.Font.GothamSemibold` replaced with `Enum.Font.GothamMedium` (`5162510`).
- **[Resolved]** `ReplicatedStorage:WaitForChild("Shared", 30)` guard added to `init.client.luau` (`5162510`).
- **[Resolved]** Missing `✕` glyph replaced with `X` and `LayoutOrder` sorting fixed on NavDock, TopHudBar, and BusinessPanel (`1dd657c`).
- **[Resolved]** Automated Mac Rojo live-sync (`scripts/Start-Rojo-Sync.command`) verified end-to-end (`1eb6f81`).
