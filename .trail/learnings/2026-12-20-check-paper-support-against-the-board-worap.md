---
title: "Check paper support against the board bevel, not just a flat plane"
author: Worap
date: 2026-12-20
branch: main
id: l-aaae3129
scope: repo
status: active
src: agent
---

## Decided
Test bearing vertices against the actual wood. Contacts must surround the pivot in both packet states.
## Tried and ruled out
A tilt alone left two contacts because the third tip sat over a bevel 0.836 mm below the board top. Moving 4 mm forward restored three contacts.
## Watch out
A grid may miss tips.
In the code: `assets/ch1_p00/rental_room.tscn` supplies the placements. `art/tools/desk_support.py` checks vertices and grid. Blender -P art/tools/pickup.py -- --desk-fit checks the revised pickup.
