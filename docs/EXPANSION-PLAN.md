# MONSOON canon expansion — phased plan

Owner direction 2026-12-21: expand to full canon — chapters 2-4, boats/motorbikes, deep co-op.
Chapter 1 is complete and verified (walkthrough 483/483, all endings, live deploy). This document
is the working plan; each phase lands behind the same verification discipline as the audit
(isolated profiles, walkthrough green, commit evidence per step).

## Canon scope targets (from MONSOON_REDESIGN_FINAL)

- 4 districts with content density (village row, temple, school, pump/pier exist; density thin)
- Boat travel along the canal network — a ride, not a teleport; motorbike on the road later
- Co-op 1-4 players with meaningful roles (host authority exists via PeerJS bridge)
- Chapters 2-4: continuation of the story after chapter 1 endings
- Party always 4, no softlocks, 5 endings already wired (chapter 1)

## Phase 1 — canal boat as a real ride (this week)

The boat_hire system currently teleports the player between 4 dock spots. Canon: the canal
is the village's artery — the ride is atmosphere (water drumming, banks sliding by, the
figure watching from the bank at night).

- [x] Boat entity: visible hull the player boards, seated camera position
- [x] Canal path: spline along the khlong connecting the 4 dock spots
- [x] Ride state: modal-free travel — player can look around, can't walk off
- [x] Water/ambient audio during ride; rain interaction
- [x] Horror beats: figure glimpses on the bank during night rides (canon GHOST scenes)
- [x] Tests: boat ride completes all 4 routes headless; no fall-through-water; save/load mid-ride safe
- [x] Verification: chapter_flow 82/82 + walkthrough 483/483 stay green

## Phase 2 — district density (week 2)

- [x] Temple grounds: 2 patrol routes + pray_npc + x_templebell/x_temple/x_chedi/q_gong/q_botany nodes present
- [x] School: classroom interior (blackboard, desks, portrait, shelf) + entry ramp/climb point + yard patrols; teacher Yaem relocated to the schoolyard
- [~] Pump house: x_pump examine + valve/pipes/clutter + q_observatory/q_relay nodes present; Ek dialogue beats are NEW CANON — gated with Phase 3 owner approval
- [x] Village row: all 16 stilt houses already enterable with interior furniture (verified: 17 climb points incl. school), loot redistribution already in place
- [x] Per-district music themes — already wired: temple/school/pump/market/chamber tracks + zone detection (verified existing, not expansion work)

## Phase 3 — chapter 2 (week 3-4)

Requires owner decision on story direction: the 5 endings diverge (witness/broadcast/sealed/names).
Recommended: chapter 2 opens from the shared epilogue (POST-TRUTH scenes exist) — the aftermath
of the exposure, the party stays in Khlong Tan. New scenes follow the dialogue_scenes.json format
(TH+EN per line, speaker ids per SPEAKER_MAP).

- [ ] Story outline approval (owner)
- [ ] Scene authoring: target 40-60 new scenes chapter 2 act 1
- [ ] VO pipeline: synth.py exists — retake flow proven
- [ ] New locations: the lower pier (ต่าล่าง) — referenced in ending text already

## Phase 4 — motorbike + road network (week 5)

- [ ] Motorbike entity on the village road; ride system sharing boat-ride infrastructure
- [ ] Road path: village to town (map extension north)

## Phase 5 — deep co-op (week 6)

- [ ] 1-4 player roles: party members distributed among players (Ton/Khim/Aom/Ek)
- [ ] Shared world state authority: items/quest flags replicate (bridge exists)
- [ ] Co-op fight: rope pull coordination
- [ ] Verification: loopback RTC tests in CI (already stabilized)

## Verification discipline

Same as audit: isolated profiles, sentinel saves, walkthrough green after every phase commit,
rendered captures for visual changes. Never break chapter 1: it is the shipping baseline.
