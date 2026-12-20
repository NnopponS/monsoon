> Historical worker notes. Parent reconciled and retested ritual.py. Follow build.py and ../NEXT.md for current work.

# Offering work log | M06-M08

Scope from owner: SWE-2.1 Max only; write only `art/market/offer.py` and this log. Parent owns builds, review, shared files, rendering, registration and trail. No Godot, git, source-asset, build-system or command execution changes were made here.

## Micro steps and evidence

1. Read `.agents/skills/monsoon-art/SKILL.md`, `art/NEXT.md`, `art/PLAN.md`, `art/TTD.md`, `art/market/TTD.md`, `art/market/probe.log`, audit sections, `src/props.gd`, `src/main.gd`, `tests/puzzle_chains.gd`, `tools/blender/build_items.py`, `tools/blender/build_items2.py`, `art/market/build.py`, `art/market/produce.py` and the parent-rendered comparison images/JSON.
2. Initial probe-only assumptions were revised against newer parent evidence. In particular, the live kite source has its paper diamond in XY while the spine/tail rig hangs in XZ; a small patch floating on an old `edge` object was therefore not a valid repair. The parent's review notes and `kite-before.png` confirm that contradiction.
3. The workspace now contains parent-rendered `incense-before/after/detail.png`, `flowers-before/after/detail.png` and `kite-before/after/detail.png` plus per-stem JSON. Those outputs supersede the earlier note that incense and kite baselines were missing.
4. `art/market/TTD.md` records the first flower material-slot trial at 77 primitives, explicit vertex paint returning the candidate to 43 primitives, early detached incense caps, upright garland cords, and the later fitting pass in which caps met nine shafts and garland ropes reached both tail buds.
5. Shared constraints retained: October 2004 central Thai materials, rice paper/oxide/turmeric/canal ink palette, repairs at points of use, no baked flame/game state, no generic filter, preserve object names/parents/transforms and use the audit's 800-triangle small-prop target as a cost warning rather than permission to erase needed structure.

## M06 | incense | ash tips

- Source/use: `assets/models/props/incense.glb`; inventory label `ธูปหอม`. Collected with flowers and candle for the spirit-shrine offering chain.
- Probe source: 1 object/mesh, 588 vertices, 316 triangles, 3 primitives, dimensions `(0.024, 0.078, 0.138)` m, Z `-0.004..0.134`, object `st`.
- Builder evidence: nine thin five-sided sticks, nine separate `tip` cylinders and a red band, joined into `st`; materials `incense`, `tip`, `band`.
- Parent visual evidence: `incense-before.png` shows twisted/fanned readable sticks but red-brown unburned ends. `incense-after.png`/`detail.png` show dark charred lengths with pale ash caps and no flame.
- Implemented in `offer.py`: use connected-piece measurement to pair the nine shafts and caps, shorten each wooden shaft slightly at the measured upper end, reseat every cap coaxially on its own shaft, darken the existing `tip` material toward char, assign upper end caps to a pale `ash_tip` variant, then apply submillimetre unevenness only to terminal tip vertices. No objects, flame, lights or emission are added.
- `verify("incense")` now checks object count/name, UV survival, original `tip` plus `ash_tip`, at least nine upper ash faces, nine measured stick/cap components, cap/end overlap and cap-axis seating, base near `-0.0040259`, tip height `0.1305..0.1365`, ash brightness at least 1.8x char, and absence of flame/emission.
- Parent cost evidence: source `(316 triangles, 3 primitives)` -> candidate `(316, 4)`. The single added primitive is the ash material split; triangle count is unchanged.

## M07 | flowers | separate outer petals by value

- Source/use: `assets/models/props/flowers.glb`; inventory label `พวงดอกไม้`. One of the three shrine offerings.
- Probe source: 43 objects/meshes, 2520 vertices, 852 triangles, 43 primitives, dimensions `(0.140, 0.230, 0.070)` m, min `(-0.067,-0.159,-0.035)`, max `(0.073,0.071,0.035)`; bud/mari names.
- Before image: hard faceted pale jasmine lumps, yellow marigold accents, sparse green leaves and two upright pale ties. The flowers had little petal structure or value separation.
- Parent review evidence: the first implementation using extra material slots produced 77 primitives. Explicit per-corner colour was then used so the candidate returned to the original 43 primitives. Upright garland cords were also judged wrong; the final parent note says ropes reach both tail buds.
- Implemented in `offer.py`: rotate/fit existing `tail*` vertices into the garland plane with the measured transform; preserve every object transform. Scallop jasmine `bud*` meshes into five outer sectors and marigold `mari*` meshes into seven smaller sectors, oriented outward from the garland centre. Assign light/shadow petal values temporarily by sector, then bake those RGB values into a `Petals` corner colour attribute and consolidate each edited flower to the shared `Painted buds` material so glTF uses `COLOR_0` rather than extra material primitives.
- `verify("flowers")` checks 43 objects, bud/mari survival, UVs, measured X/Y footprint, the deliberately revised Z envelope (`-0.0164..0.021` from parent JSON), at least two fitted non-upright tails, exactly one material slot per edited flower, vertex-colour presence and contrast, scalloped silhouettes, and marigold focal spread.
- Parent cost evidence: source `(852, 43)` -> candidate `(852, 43)`. No triangle or primitive increase.

## M08 | kite | repair one seam

- Source/use: `assets/models/props/kite.glb`; inventory label `ว่าวของโอ๊ต`, returned in the kites side quest. Dialogue supports a handled child's kite with a visible mend.
- Probe source: 18 objects/meshes, 1824 vertices, 920 triangles, 18 primitives, dimensions `(0.352,0.352,0.657)` m, Z `-0.415..0.242`; names include `paper_top`, `spine`, `spar`, four `edge*` pieces, `bridle` and tail parts.
- Parent visual evidence: `kite-before.png` shows a horizontal paper diamond intersected by vertical strings/spars. `kite-after.png` shows a coherent vertical cambered diamond with rice-paper, oxide and canal-dye panels, a small pale rectangular mend, refitted edge cords and the tail still descending from the foot.
- Implemented in `offer.py`: preserve all 18 objects and their transforms, replace only the inconsistent `paper_top` mesh data with a shallow cambered vertical diamond in the rig plane, include one slightly raised pale paper-mend panel in that mesh, create a UV layer, use flat rice/oxide/canal/mend materials, refit existing edge/spine/bridle cord vertices between measured world endpoints, and slightly narrow the existing bows. No nodes are added or removed.
- This is intentionally not the discarded “tape appended to one old horizontal edge” approach: that approach failed the live trial because the old edge plane did not represent the kite seam. The mend is now part of the actual paper surface, satisfying the row's reversed-face risk directly.
- `verify("kite")` checks 18 objects and required names, sail UVs/materials, exactly two reimported paper-mend triangles, vertical span and shallow Y camber, front-facing normals, measured mend span, tailstring contact within 2 mm of the sail foot, tail Z anchor at `-0.415`, final vertical-rig bounds from parent JSON, and central lowest-anchor radius.
- Parent cost evidence: source `(920 triangles, 18 primitives)` -> candidate `(818, 21)`. Triangle count drops by 102 but remains 18 above the nominal 800-triangle small-prop target; primitives rise by 3 because the four sail value materials are separate glTF primitives.

## Current status and parent checkpoints

- `art/market/offer.py` has been reconciled with the parent-rendered evidence and the successful trial directions above. It contains zero-arg `incense()`, `flowers()`, `kite()` plus `verify(stem)`; no CLI, import/export, rendering or file IO.
- Registration is parent-owned and currently must be checked deliberately: the live `art/market/build.py` group key observed in the shared workspace is named `ritual`, while the owner's assignment table names `offer.py`. I did not edit that shared file.
- Because commands are unavailable in this pass, the edited `offer.py` has not been executed after reconciliation. Parent next safe step: archive/backup any existing staged masters/exports as required, register or copy the reconciled module as appropriate, run one stem at a time through the owner harness, then compare fresh reimport JSON and `*-after.png`/`*-detail.png` against the evidence above. No owner approval or live asset replacement is implied.
