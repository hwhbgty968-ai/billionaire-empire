# BILLIONAIRE EMPIRE

**START SMALL. THINK BIG. BUILD EVERYTHING.**

A complete, server-authoritative Roblox business simulator, tycoon, and city builder built in strict Luau (`--!strict`) with Rojo.

**Current Release:** `1.0.0-rc1` (All 8 Development Phases Implemented & Verified)

## Highlights

- **8 Industries & 11 Businesses:** Retail, Food & Restaurants, Entertainment, Technology, Real Estate, Transport, Hotels & Hospitality, and Manufacturing — each with procedural 3D buildings, Level 1–10 upgrades, expenses, valuations, and live overhead billboards.
- **Full Construction System:** 20 architectural items across 6 categories, 3 one-click Building Templates, Grid (4-stud) & Fine (1-stud) snap, 90° rotation, Move, Delete (75% refund), server-authoritative 30-step Undo/Redo, searchable catalogue, favourites, business footprint protection, and mobile-friendly controls.
- **8 Employee Roles & Pooled NPC Customers:** Hire, train (Skill Lv 1–5), and manage Cashiers, Assistants, Chefs, Cleaners, Managers, Engineers, Security, and Delivery Workers alongside lightweight, satisfaction-driven NPC customers with floating `+$XX` revenue popups.
- **7 Unlockable City Districts + Secret Area:** Starter, Commercial, Industrial, Entertainment, Technology, Luxury, and International Business Districts with 3D landmarks, parks, revenue bonuses, Fast Travel, and the hidden **Founders Sky Vault**.
- **Drivable 3D Vehicles & Luxury Collections:** Spawnable `VehicleSeat` vehicles (coupe, sedan, hypercar, yacht, jet) plus luxury estates (mansions, pools, gardens, garages, private cinemas, HQ offices), trophies, and executive outfits.
- **Multiplayer & Social:** Plot visiting, business tours, live Server Empires directory, Showcase Endorsements, and permission-controlled Partnerships.
- **Quests, Prestige, World Events & Leaderboards:** 8 quests/achievements, non-punishing optional Daily Rewards, Empire Prestige (`+50%` permanent revenue/level), 6 rotating World Events, Dynamic World Market, Day/Night cycle, `OrderedDataStore` Global Leaderboard, Photo Mode (`P`), and Audio Controller (`M`).
- **Optional Fair Monetisation:** Idempotent `MarketplaceService.ProcessReceipt` and GamePass verification using configurable placeholder IDs (`0`) until owner approval.
- **All 11 Functional UI Tabs:** `Home`, `Build`, `Businesses`, `Employees`, `Upgrades`, `City`, `Vehicles`, `Collections`, `Quests`, `Shop`, `Profile` — zero dead or fake buttons.

## Getting Started in Roblox Studio

```bash
# 1. Verify compilation, run all 22 Luau unit tests, and build .rbxl
./tests/verify_build.sh

# 2. Open build/billionaire-empire.rbxl in Roblox Studio and press Play!
#    Or live-sync directly with:
rojo serve
```

## Documentation

- [PROJECT_STATUS.md](PROJECT_STATUS.md)
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md)
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md)
- [TESTING_REPORT.md](TESTING_REPORT.md)
- [KNOWN_ISSUES.md](KNOWN_ISSUES.md)
