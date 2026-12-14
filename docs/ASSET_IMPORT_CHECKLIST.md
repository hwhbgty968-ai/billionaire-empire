# AVERON SAFE MODEL-IMPORT CHECKLIST

Run every single step below before inserting ANY free Toolbox / Creator Store model into AVERON:

1. **Licence & Cost Check:** Confirm the asset is **FREE** (0 Robux) and published for open Creator Store / Roblox experience use. Record Name, Creator, Asset ID, and Licence in [ASSET_LOG.md](./ASSET_LOG.md).
2. **Script & Backdoor Scan (Mandatory):**
   - Inspect all descendants for `Script`, `LocalScript`, `ModuleScript`, `RemoteEvent`, `RemoteFunction`, or suspicious `StringValue` loaders.
   - **Delete ALL scripts that are not authored by AVERON.** Zero exceptions.
   - Verify no hidden `require(numericId)` or `getfenv` / `loadstring` exists anywhere.
3. **Scale & Proportions:** Verify real-world Roblox scale (`1 stud ≈ 0.28m`, average R15 avatar ≈ `5.5 studs` tall). Doors ~`8–9 studs` tall; benches ~`1.8–2.2 studs` seat height; cars ~`6.5–7.5 studs` wide.
4. **Pivot Alignment:** Set `Model.WorldPivot` cleanly at the bottom-center ground contact point (`Y = 0` relative to floor) so placement never floats or clips.
5. **Physics & Collision Flags:**
   - Static props/buildings: `Anchored = true`.
   - Detailed decorative trim/leaves/bollard glass: `CanCollide = false`, `CanQuery = false`, `CanTouch = false` to save physics/raycast budget.
   - Walkable floors/ramps/stairs/curbs: `CanCollide = true`, smooth collision hull (`CollisionFidelity = PreciseConvexDecomposition` or clean invisible box proxy).
6. **Rendering & LOD (`RenderFidelity`):**
   - Hero midground/foreground meshes: `RenderFidelity = Automatic` (or `Performance` for small distant props).
   - Enable `CastShadow = false` on tiny decorative meshes, foliage sub-clusters, and glass panes to protect mobile FPS.
7. **Naming & Streaming Tags:**
   - Rename cleanly in PascalCase (e.g., `BenchModernGlow`, `BollardWarm01`, `SportsCarBlack01`).
   - Tag with canonical `CollectionService` tags from `src/shared/Config/StreamingTags.luau` (`AveronHeroLandmark`, `AveronDistrictProp`, `AveronImportedMesh`, `AveronNightLight`, etc.).
   - Place the `.rbxm`/asset reference in the matching `assets/<category>/` folder.
