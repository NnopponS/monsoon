---
title: A04 art integration + milestone A verification patterns
author: NnopponS
date: 2026-12-20
branch: main
id: 2026-12-20-a04-integration
scope: integration
status: verified
src: https://app.devin.ai/sessions/913cf854432247c793e7dfdb4bac4301
---

Integration patterns proven during the A04 swap of all 68 source pairs plus alternatives:

- Whole-scene-consumed GLBs (ghosts, trees, props) are safe to swap when the export
  preserves every live node name and animation; verify with a node-set diff before copying.
- Generic consumers (`find_children("*","MeshInstance3D")`) make node-name-changing merges
  safe — the loading-path verification is a code grep, not a guess.
- Blender desk-fit coordinates map to Godot as (bx, bz, -by) with quaternions mapping
  (w,qx,qy,qz) to (w,qx,qz,-qy); validate Euler extraction with a numeric roundtrip before
  writing .tscn values.
- The recorder stow bug pattern: props driven by sheet visibility need an explicit stow on
  canon entry or they overlap cinematics.
- Joypad activation: the project input map has no ui_accept joypad binding — raw
  JOY_BUTTON_A events must be routed to the focused Button manually.
