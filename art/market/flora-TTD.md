> Historical worker notes. Parent reconciled and retested flora.py and canopy.py. Follow build.py and ../NEXT.md for current work.

# Flora TTD | M16–M23

Scope for this worker: `art/market/flora.py` and this log only. Parent owns builds, rendering, registration, shared files, review, assets, Godot, git and trail. No approval, live replacement, Blender build, export, render or validation command is implied by this log.

## Micro-step log

1. Read `.agents/skills/monsoon-art/SKILL.md`, `lessons.md`, `art/NEXT.md`, `art/PLAN.md`, `docs/GAME-AUDIT.md` sections 2/7, `art/market/probe.log`, `art/market/TTD.md`, `art/market/build.py`, `compare.py`, `check_models.py`, `baselines.py` and the parallel worker logs/modules now present for reed, offering, food and cargo.
2. Inspected the matched source frames: `../comparisons/cc0_bamboo-before.png` (framing 5.2549 m), `cc0_bambooleaf-before.png` (2.8289 m), `palm_v0-before.png` (11.3618 m), `palm_v1-before.png` (12.4324 m), `palm_v2-before.png` (12.0607 m), `tree_v0-before.png` (11.1641 m), `tree_v1-before.png` (11.1651 m), `tree_v2-before.png` (14.1137 m), plus the contact-sheet scale in `art/market/baseline.png`.
3. Traced usage: `src/khlong_tan.gd:700-758` instances five bamboo clumps with six leaf crowns per clump, randomly rotating/scaling them and darkening their materials toward rain-olive. `src/khlong_tan.gd:1235-1265` rotates/scales 35 palms and multiplies all surfaces by a dark olive factor. `src/khlong_tan.gd:1268-1287` places ten broadleaf trees; `src/outskirts.gd:429-464` also extracts a tree mesh for the 240-instance outskirts ring.
4. Inspected local builders. `tools/blender/build_palm.py` proves the three palms are single joined `PalmTree` meshes with material slots `bark`, `bark_ring`, `leaf`, `leaf_dark`, `rib` and `coconut`; fronds are disconnected leaflet quads along separate rib tubes. `tools/blender/convert_prop.py` proves the CC0 prop pipeline used by cargo: one joined mesh under `RootNode`, flat slot colour baked into corner `Color`, one `prop_vcol` material, applied transforms. The two bamboo rows match that shape. `tools/blender/build_tree.py` is not the current 68/88/101-object source shape because it joins everything into `BroadleafTree`; the actual trees remain separate `Cone*` and `Icosphere*` primitives. `retint_tree.py` is evidence that flat slot colours, not image detail, are the relevant tree surface model.
5. A shell/binary GLB accessor dump was unavailable in this restricted pass and one read-only Python probe was rejected, so exact accessor values remain unchecked. Per instruction, this implementation relies on probe measurements, source code, adaptive Blender scene inspection and the matched before images. No Blender/build/render command was run here.
6. Design decision after inspecting cargo's successful round trip: use the existing corner `Color` attribute for the two CC0 bamboo assets rather than adding materials or primitives. Use material-copy assignment for palms because their art materials already encode leaf/rib/bark purpose. Use whole-object material assignment or mesh-local vertex offsets for trees so each existing one-primitive object remains one primitive.

## M16 | `assets/models/props/cc0_bamboo.glb` | fade culm nodes

### Evidence

- Probe: 2 objects (`RootNode`, `Bamboo_4`), 1 mesh, 1,344 vertices, 644 triangles, 1 primitive; dimensions `.875 × .921 × 4.500 m`, Z range `0..4.5`.
- Before frame: one very tall clean green culm with visible node rings and sparse side leaves. The nodes are present geometrically but nearly the same nursery green as the internodes; at aisle distance the vertical rhythm disappears.
- Usage: source is instanced 25 times in five rotated/scaled canal-edge clumps, then darkened in runtime. Edits must live in the source mesh/colour data and survive multiplication; no object placement trick is useful.
- Rejection test: base or height shifts. No topology, object, parent, pivot, UV or image change is acceptable.

### Planned fit

- Keep `Bamboo_4`, `RootNode`, all transforms, topology and the single material/primitive untouched.
- Measure the culm axis from low vertices in world space, detect narrow horizontal node-loop concentrations, with an even-node fallback only if the mesh loops are irregular.
- Repaint only existing corner colours on the culm in those node bands: lower nodes toward dark canal-olive flood stain, upper nodes toward pale sun-faded straw. Leaves and internodes keep their existing colour. Alpha remains unchanged.

### Intended verification raises

Missing/incorrect object or parent counts; vertex/triangle drift; base Z movement; height/footprint drift; missing or corrupt colour attribute/UV/image; fewer than four detected faded bands; insufficient lower-versus-upper node value separation; alpha loss.

## M17 | `assets/models/props/cc0_bambooleaf.glb` | break up tip values

### Evidence

- Probe: 2 objects (`RootNode`, `Bamboo_1`), 1 mesh, 180 vertices, 82 triangles, 1 primitive; dimensions `1.643 × .310 × 2.200 m`, Z range `0..2.2`.
- Before frame: three/four large flat olive leaves radiating from a pale stalk. Their tips share nearly the same value, so the crown reads as one plastic cutout when repeated six times per bamboo clump.
- Usage: randomly rotated/scaled small crowns at clump tops. Because repetition is high, variation must be inside the asset but restrained enough not to look like noise.
- Rejection test: backface holes or lost alpha. Geometry, material count and the original image/UV contract must not be disturbed.

### Planned fit

- Keep the mesh and single `prop_vcol` surface. Do not split faces, delete backfaces, add primitives or alter UVs.
- Use radial-plus-height exposure, not a blanket tint: sunlit outer/upright tips mix toward pale turmeric-straw while lower/opposite tips deepen toward canal teal. Midleaf and stalk remain original through the existing corner colour layer.

### Intended verification raises

Missing/incorrect object or parent counts; vertex/triangle drift; missing colour attribute; non-finite UVs; changed base/height; absent sunlit or shadowed tip corners; insufficient tip luminance separation; alpha below the source opaque contract or backface culling becoming enabled.

## M18 | `assets/models/flora/palm_v0.glb` | split one low frond tip

### Evidence

- Probe: 1 object/mesh `PalmTree`, 8,745 vertices, 6,996 triangles, 6 primitives; dimensions `6.118 × 5.609 × 7.269 m`, Z range `-.026..7.243`.
- Before frame: a readable coconut palm but the drooping lower fronds terminate in evenly spaced comb teeth. None carries the monsoon-torn accent visible at market distance.
- Builder evidence: fronds are separate rib curves with independent leaflet quads; material names identify leaf, dark leaf, rib, bark and coconut after joining. This permits one fitted low-frond edit without touching the trunk socket.
- Rejection test: trunk socket changes. Base contact, crown attachment and coconut/bark materials must remain fixed.

### Planned fit

- Reconstruct rib connectivity from mesh edges, choose the rib whose outer end has the lowest droop, then select only leaflets aligned to its outer quarter.
- Slightly increase the distal rib droop. Stretch alternate terminal leaflet free ends into uneven forward/backward and left/right streamers, leaving their bases near the rib. This is a torn fork silhouette, not a generic noise pass.
- Do not alter trunk/bark/coconut vertices, object transform, topology or material count.

### Intended verification raises

Missing `PalmTree` or contract drift; missing rib/leaf components; fewer than eight rib sockets near the crown; too few terminal leaflets; maximum terminal leaflet length not extended beyond the source comb range; insufficient lateral fork separation; base movement.

## M19 | `assets/models/flora/palm_v1.glb` | vary frond droop

### Evidence

- Probe: 1 object/mesh `PalmTree`, 7,515 vertices, 6,068 triangles, 6 primitives; dimensions `5.741 × 6.128 × 8.197 m`, Z range `-.028..8.169`.
- Before frame: trunk height/lean differs from v0, but the crown still forms a similarly even radial umbrella. Rejection test says it must not read as the same outline as v0.
- Usage: palms rotate randomly through a 35-tree row, so a built-in asymmetric droop remains visible under rotation and does not depend on compass direction.

### Planned fit

- Estimate the crown centre from the upper bark vertices. Move only leaf/rib vertices outside a socket-protection radius.
- Apply two broad art-directed sectors: one monsoon-weighted sector droops up to about `.36 m` at the outer canopy; the opposite sector lifts up to about `.25 m`. The smooth radial ramp is zero at the crown, preserving every socket.
- No horizontal translation, topology change or coconut movement.

### Intended verification raises

Contract drift; missing crown/rib/leaves; too few outer vertices in either sector; high-sector mean not sufficiently above low-sector mean; socket vertices detached; base movement or horizontal footprint drift.

## M20 | `assets/models/flora/palm_v2.glb` | bleach exposed tips

### Evidence

- Probe: 1 object/mesh `PalmTree`, 7,815 vertices, 6,208 triangles, 6 primitives; dimensions `6.076 × 5.800 × 7.881 m`, Z range `-.016..7.864`.
- Before frame: crown values are mostly uniform deep olive/yellow; outer exposed leaflets do not separate from the shaded crown. Runtime darkens all surfaces further, so the asset needs restrained value separation rather than another overall tint.
- Rejection test: lost canopy contrast at distance. A blanket pale ring is explicitly unsuitable.

### Planned fit

- Identify disconnected leaf/leaf_dark leaflet components. Rank them by outer radius, height above the shaded crown and one windward exposure sector.
- Copy the existing leaf materials into only two shared sun-tip variants and assign roughly the most exposed tenth of leaflets, preserving both original materials for the majority of the canopy. Rib, bark and coconut slots stay unchanged.
- No geometry, UV, image, object-name or transform change.

### Intended verification raises

Missing copied sun-tip materials or originals; too few/many reassigned leaflets; one of the two source leaf tones missing; sun-tip colours not measurably lighter; original canopy no longer dominant; contract/base drift.

## M21 | `assets/models/flora/tree_v0.glb` | separate canopy masses by value

### Evidence

- Probe: 88 objects/meshes, 4,776 vertices, 1,744 triangles, 88 primitives; dimensions `9.807 × 10.409 × 6.076 m`, Z range `-.060..6.017`; first names `Cone*`, `Icosphere*`.
- Before frame: many separate faceted leaf islands over pale branch cones, but leaf values cluster in a narrow olive band. The canopy reads as scattered noise rather than large sunlit/recessed masses.
- Audit performance note: tree primitive counts are already high. Row rejection is more than 88 primitives, so no object splitting or per-face material breakup is acceptable.

### Planned fit

- Preserve every object, mesh, pivot, transform and one-material primitive.
- Use leaf-object positions to form two contiguous value masses: upper/sun-side icospheres receive a shared brighter rain-olive copy; lower/interior icospheres receive a shared deep canal-shadow copy. Mid canopy keeps existing materials. Branch/trunk cones are untouched.

### Intended verification raises

Object/mesh/triangle count drift; any tree object with more than one material slot; missing sun/recess groups or insufficient spatial coverage; less than three readable canopy values; base/height/footprint drift.

## M22 | `assets/models/flora/tree_v1.glb` | open a canopy gap

### Evidence

- Probe: 68 objects/meshes, 3,684 vertices, 1,352 triangles, 68 primitives; dimensions `9.121 × 8.279 × 5.188 m`, Z range `-.059..5.129`.
- Before frame: leaf islands surround the pale branch scaffold but the central upper crown still lacks one deliberate break large enough to read at game distance.
- Row rejection is more than 68 primitives; deletion or object creation is not acceptable.

### Planned fit

- Use trunk/base vertices to estimate the central axis. Choose the two central mid-upper leaf objects by their stable object pivots/positions.
- Move those objects' mesh vertices in opposite horizontal directions inside their existing mesh data, about `.34 m` each with a small vertical stagger. Object transforms and names remain unchanged; the pivoted cluster appears offset because its vertices moved locally.
- Do not resize the trunk, delete leaf objects, add primitives or change material assignment.

### Intended verification raises

Object/mesh/triangle count or primitive-slot drift; missing central pair; corrected mesh centroids not displaced in opposite directions; base movement; footprint/height expansion beyond tolerance. Pivot/centre interpretation is the main uncertainty because binary accessors could not be inspected here.

## M23 | `assets/models/flora/tree_v2.glb` | offset one crown cluster

### Evidence

- Probe: 101 objects/meshes, 5,478 vertices, 2,000 triangles, 101 primitives; dimensions `12.348 × 11.907 × 6.305 m`, Z range `-.061..6.244`.
- Before frame: the broad crown is dense and horizontally repetitive. No single high cluster breaks the canopy rhythm.
- Row rejection is more than 101 primitives; the edit must reuse one existing crown `Icosphere*`.

### Planned fit

- Choose one high crown leaf object using height plus outward position. Move its vertices roughly `.48 m` outward and `.16 m` upward in mesh-local space while preserving the object transform, pivot, name and material.
- The result should read as a wind-shown asymmetric crown lobe, not a resized or duplicated canopy.

### Intended verification raises

Object/mesh/triangle count or primitive-slot drift; selected cluster centroid not offset in the planned direction; base movement; excessive footprint/height expansion. As with M22, the exact pivot/centre contract is pending the parent's first Blender inspection.

## Pending parent Blender checks

- First safe parent action: run the existing isolated trial/build harness one stem at a time, never in parallel against shared masters/exports. Inspect the after and detail frames at full size and thumbnail/game distance before accepting any threshold change.
- Confirm cc0 corner-colour round trip on bamboo exactly as cargo did; if colour contrast is absent, inspect `Color` attribute export rather than adding materials.
- Confirm bamboo node-band detection lands on physical rings rather than internode faces. If the adaptive detector hits fewer than four bands, inspect z-loop histograms before loosening verification.
- Confirm bambooleaf alpha/backface behaviour in the reimport. The module must not repair this by face duplication.
- For palms, inspect rest crown/socket contact and compare v0/v1 silhouettes directly. Geometry edits are intentionally restrained to leaf/rib vertices outside the socket.
- For trees, inspect actual `Cone`/`Icosphere` transforms in the first Blender run. If pivots are identity rather than cluster positions, remeasure object-local centres before another revision; do not simply relax the displacement checks.
- Record final source/candidate triangle and primitive deltas in `art/market/TTD.md` by parent handoff. No row is approved by technical checks alone.
