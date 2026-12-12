# MONSOON asset builders — pure-python GLB pipeline

`glbkit.py` is the canonical way architecture/props are authored for this game (same method as the Mali store):
pure Python writing GLB bytes — numpy+struct, Y-up metric frame, per-face grain-aligned UVs, textures embedded.

Rules:
- Y-up, meters. Player eye height ~1.6. Thai stilt house: floor at 1.85m, walls 2.35m.
- Textures embedded in the GLB (PNG/JPEG bytes) — no external file deps.
- After adding a GLB to assets/, run `Godot --headless --editor --quit --path .` once to generate .import files.
- Test render with blender headless if available, or trust the numbers: verify bounding boxes numerically.
