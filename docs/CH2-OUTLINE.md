# MONSOON Chapter 2 — story outline (owner-approved direction 2026-12-21)

Direction: continue from the shared POST-TRUTH epilogue. The party stays in
Khlong Tan after the exposure. Endings are not contradicted — chapter 2 opens
in the space they share: the truth is out, the dead are named, but the village
has to live with what that means.

## Premise

Three weeks after the storm night. The water is down. The inquest is open.
Ton, Khim, Aom and Ek stay to help rebuild — and to finish the one job the
endings left open: the belongings of the dead, recovered from the hidden
chamber, must go back to the families. Not every family is in Khlong Tan.
Some are downstream at **ตาล่าง (Ta Lang)** — the lower pier settlement the
flood hit first and the maps forgot.

## Act structure (act 1 target: 40-60 scenes total chapter, act 1 ~15)

### Act 1 — ของที่ต้องคืน (What must be returned)

1. **C2A1-01..03 opening**: a quiet morning that is wrong in small ways —
   the radio works again, Sek signs off for good, one cassette tape remains
   in Ton's deck that nobody remembers recording.
2. **C2A1-04..05 decision**: the belongings crate at Ton's house. Kla asks
   to come. The party refuses nothing — he is done hiding.
3. **C2A1-06..07 boat south**: first use of the extended boat route beyond
   the temple — the canal narrows, the water reads wrong (boat-ride glimpse
   infrastructure reused with new beats).
4. **C2A1-08..10 Ta Lang arrival**: a settlement of patched boats and
   graves without names. The families take the returned items — gratitude
   mixed with anger that it took a year.
5. **C2A1-11..13 the unclaimed**: one bundle nobody claims. Aom's lantern
   answers it. The unnamed dead followed the crate south — not hunting,
   waiting. Horror rule: they cannot be fought, only named.
6. **C2A1-14..15 hook into act 2**: a name surfaces — a victim who was on
   no casualty list, because she was never counted as living in Khlong Tan.
   The falsified evacuation report cut deeper than anyone knew. Nop (the
   ex-apprentice) is tied to it.

### Act 2 — คนที่ไม่มีในรายชื่อ (The one not on the list) — outline only for now
### Act 3 — น้ำที่ไม่ยอมลด (The water that won't fall) — outline only

## Canon rules inherited (binding)

- Party always 4, bots fill, no softlocks, checkpoint never restarts the game
- Ghosts: old guardians are not evil; new dead can point at evidence
- The unnamed dead cannot be combat-solved — naming is the mechanic
  (investigation tree extension, consistent with canon truth-finding)
- New dialogue follows dialogue_scenes.json format: id, speaker (must exist
  in SPEAKER_MAP), th, en, voice_context null
- New speakers needed: none for act 1 — reuse existing cast incl. ชาวบ้าน,
  เจ้าของบ้าน, คนงาน, plus new villager variants via villager_voice

## Implementation notes

- Scene ids: C2A1-NN-xxx lines within scene key C2A1-NN
- VO: synth.py pipeline proven; voice_context null until retake pass
- Wiring: canon_player + zone triggers; boat route extension south past the
  temple is the first geometry work (shares boat_ride infrastructure)
