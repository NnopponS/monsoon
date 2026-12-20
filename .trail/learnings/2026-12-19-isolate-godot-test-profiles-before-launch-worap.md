---
title: Isolate Godot test profiles before launch
author: Worap
date: 2026-12-19
branch: main
id: l-96683956
scope: repo
status: active
src: agent
touches:
  - tests/walkthrough.gd
  - src/main.gd
---

tests/walkthrough.gd clears options and the default save, and src/main.gd begin removes slot 1. Use a fresh disposable APPDATA per Windows test and verify user data location. See docs/GAME-AUDIT.md.
