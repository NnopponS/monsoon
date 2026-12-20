---
name: monsoon-art
description: Resume the MONSOON audit and staged Blender work in Devin or Codex. Use for Thai flood-market assets, matched GLB review, one-model work orders and interruption handoffs.
---

# Run one reviewable change

Read art/NEXT.md for the active row, art/PLAN.md, art/TTD.md and the target family TTD. Check docs/GAME-AUDIT.md sections 2 and 7 and the applicable source image. Resolve a stale log against disk before editing. Explicit owner scope comes first. During Blender review stay under art for production work, leave assets and src intact, keep art/.gdignore, and do not launch Godot. The walkthrough can delete progress.

## Before touching geometry

1. Run git status --short and python art/check_models.py. Record the total and target row. Exit 1 with unfinished rows is expected. A traceback or a new failing row needs investigation. Check whether a generator overwrites siblings. Protect existing manual masters.
2. In the family TTD record ID, source, one visible problem, evidence, proposed change, what must stay fixed, failure test and next command. If unsure, compare two plausible causes with one cheap observation. For example, inspect material slots and face winding before repainting a dark blade. Report observations and decisions concisely.
3. Trace the filename into src and inspect the Blender import. Measure world-space vertices, parent, local origin, unit scale, materials, textures, UVs, skins, clips and attachment points. Photograph the source with a locked camera. Establish where gravity acts and what supports the object. Do not transfer a Godot Y-up coordinate directly to Blender Z-up.

## Build and inspect

- Choose one readable change at game distance. Use silhouette for shape, surface colour for wear, geometry for contact. Compare with one neighbouring prop. Respect Thai lettering, October 2004 materials and story state. No invented clue, baked light, trigger or moving gameplay state.
- For market work follow art/market/build.py. Check GROUPS first. For a registered edit run Blender with -P art/market/trial.py -- STEM in isolation. The trial uses a temporary directory and logs its result. Keep any existing pair intact. Keep named nodes, edit vertices in local space or convert world points through the inverse world matrix. Preserve joints, skin weights and pivots. For rigged work use the family verifier and inspect rest, extreme pose and contact frames. Never apply the static prop recipe blindly to a rig.
- Save one editable master and packed GLB. Reimport into an empty scene. Compare parent transforms, dimensions, embedded images, triangle and primitive deltas. Add one task-specific measurement. Render from the same source bounds and inspect both images. Use a second angle for hidden contacts. Judge silhouette at small size, seams at full size. If two revisions fail the same check, remeasure the assumption before another build.
- Run python art/check_models.py --write and inspect the specific row and global delta. Run git diff --exit-code HEAD -- assets and git ls-files --others --exclude-standard assets. Never call a structurally checked asset approved. Identify remaining uncertainty and the owner review gate.

## Choose the smallest decisive check

- If a model looks wrong, separate shape, camera, shading and attachment. Change one variable on a temporary copy. Write down what result would disprove the proposed fix before spending a render. Record the measurement and decision.
- If exported props touch, test both staged sides together. Use Blender with -P art/tools/contact.py for the recorder pair. For the ledger use python art/places/ledger.py because its shader projects local coordinates. For clothing measure the skinned surface over motion with art/outskirts/fit.py. Inspect the actual composite, including the near and far sides.
- For batch handoff run Blender with -P art/reopen.py. Compare art/stage.md with art/coverage.md. New procedural assets have no original row. Run python art/check_models.py separately to catch missing originals. Log the exact commands and mark untested views explicitly.

## Checkpoint after each step

Update the family TTD and the cursor in art/NEXT.md before switching tasks or approaching a limit. Record the last successful command, current files, measured result, untested items, and first safe next action. On interruption first check for a partial pair and inspect it before regenerating. A master on disk alone does not prove success.

After each task, read lessons.md. Append or amend one entry only if evidence changes a future decision. Include symptom, cause, correction, regression check and evidence path. Retire contradicted entries. If there is no new lesson, record the result only in the TTD. Keep the next agent's instructions short and executable.

## Check the handoff

Run python art/handoff.py from the repository root. It checks the local inventory, costs, review links, selected cursor, source coverage, ledger projection and live-path changes. If it reports an outdated inventory, inspect the named pair and run Blender with -P art/reopen.py before updating counts. If it finds an unexpected live change, identify its owner and preserve it. Use the family test for each claimed improvement. Handoff validation alone cannot certify contact, motion or visual quality.
