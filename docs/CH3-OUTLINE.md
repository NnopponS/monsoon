# MONSOON Chapter 3 — story outline (continuation of the owner-approved POST-TRUTH line)

Chapter 2 closed with four graves still unnamed and Kla vowing to ask.
Chapter 3 turns that vow into the engine: one of the remaining graves is
NOT a flood victim. The monsoon didn't put them there — a person did,
years before the water ever rose.

## Premise

Months after the second surge. The inquest into the 2546 flood is closing,
and an assessment team arrives to finalize the official record — with quiet
pressure on the village to sign a tidy version. Kla's grave work, now
methodical, hits grave four: the bones are wrong. Too old for the flood,
and the injury is no drowning. The only witness old enough to remember is
not a person — it is the thing that watches the canal.

## Act structure (12 scenes per act target)

### Act 1 — หลุมที่ไม่ใช่ของน้ำ (The grave that isn't the flood's)

1. The assessment team: polite, tired, carrying a pre-written summary.
2. The village is asked to sign. Ton recognizes the shape of the original sin —
   paper that says what never happened.
3. Kla's ledger progress: graves one, two, five partial. Grave four: the
   exhumation rites stall — the caretaker reads the bones and goes quiet.
4. Not a drowning. An old break. And the soil wrong for the flood year.
5. Who buried someone in the nameless row before the row existed?
6. Aom at the teak: the lantern burns wrong — not grief, not anger. Recognition.

### Act 2 — สิ่งที่คลองจำได้ (What the canal remembers)
### Act 3 — คนแก่ที่ยังอยู่ (The old one still living)

## Canon rules inherited (binding)

- The unnamed-dead mechanic stays non-combat: truth and naming, not fighting
- The canal guardian is a watcher, never a weapon; communion through Aom's
  lantern is costly and fragmentary — it remembers water, not words
- No softlocks; every act chains through interactable trigger points with
  meta-gated fallbacks exactly like the ch2 pattern
- New speaker candidates already in SPEAKER_MAP: เจ้าหน้าที่ไปรษณีย์ pattern —
  reuse คนงาน/ชาวบ้าน/เจ้าของบ้าน for the team; the assessor can reuse
  "เจ้าหน้าที่ไปรษณีย์"? No — assessor needs a new speaker entry (add to SPEAKER_MAP)

## Implementation notes

- Scene ids C3A1-NN etc., same dialogue_scenes.json format
- Triggers extend the c2_* node pattern: assessment tent at the temple
  grounds, grave four at the red-dirt mound (new geometry: the mound itself)
- The red-dirt mound is referenced in C2A3-06 dialogue but not yet built —
  chapter 3 geometry starts there
