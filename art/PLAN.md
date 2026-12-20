# MONSOON | Blender first
Read this and ../docs/GAME-AUDIT.md (sections 2 and 7) before editing. Runtime, saves, audio, integration and all other work wait until art approval. Source baseline 5417815. No overwriting original GLBs. No Godot launches. No extracted reference assets.

Owner reconfirmed after reviewing the options. Keep the game unchanged and continue Blender revisions. No approval for runtime work.

## Direction
Central Thailand, October 2004. A flooded riverside market, a missing name and a tape that disagrees with the town. Study POSTAL: Brain Damaged for exaggerated readable silhouettes and chunky painted planes. Keep our own cast, period objects and haunting. Ink shadows #172627, canal teal #316360, oxide #9c4831, turmeric #d79841, rice paper #e0cba0. Vary values by material. Use sun bleach, tide marks, dark recesses, edge wear, seams, knots and repairs at points of use. Prioritize silhouette and purposeful geometry, then painted detail. No blanket filters or random greebles. Preserve anatomy, pivots, animation, scale in metres, Thai text, named contacts and markers. Aim for the budgets in the audit. Keep working masters out of runtime.

## TTD and ownership

Family checkboxes track staged source pairs only. See TTD.md for outstanding review.
Each source family owns build.py, TTD.md, masters/, exports/ and preview.png. Check NEXT.md before rebuilding any family. Use isolated trials for existing pairs. Update TTD before work, after each step and at any interruption. Record each source path, planned change, failing or baseline check, actual change, verification, remaining issues and exact resume command. Never mark art approved from technical checks alone. One editable .blend and one GLB candidate per model, named by source stem. Reopen exports and render contact sheets from candidates. Blender 5.2.2 LTS. Run from repository root using `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/FAMILY/build.py`. No live replacements. Review before integration.

- [x] people: assets/models/characters, ch1_player_hands, ch1_gate/ton_latch_hand, models/weapons/fp_hands. Mali first. Cloth folds, facial planes, fitted collar and believable finger details.
- [x] spirits: models/enemies and ch1_boatman. Rope, water, ominous asymmetric silhouettes. Preserve readable attack poses.
- [x] places: ch1_mali, models/districts, props/house_v*, pump_house, school, spirit_house, stilt_house, temple, loudspeaker_tower. Thai joinery, sagging eaves, lived-in shopfronts and flood lines.
- [x] tools: ch1_p00, ch1_gate/forge_pull, models/weapons/reel_recorder, props/club, knife, flaregun, cassette, battery, oilcan. Mechanical focal detail, screws, grips, taped repairs, label wear.
- [x] market: models/flora and every remaining models/props asset. Tropical vegetation, fish, produce, boats, offerings, baskets. Group repeated detail by material.
- [ ] Compare renders and fix outliers. Inventory additional procedural-only Godot objects separately. Approve with owner before swapping any live models.
- [ ] After approval only: follow GAME-AUDIT milestones A to E. Protect progress, profile real devices, integrate the street, tune combat and sound, expand districts.
