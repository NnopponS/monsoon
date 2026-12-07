# Monsoon valley surface plates

The village uses original, seeded linework: eight neutral plates modulate the
object colours rather than replacing the colour script. Run `python draw_atlas.py`
with Pillow to regenerate the atlas in this directory. No external art is used.

| Top row | Lower row |
|---|---|
| Limewash: damp patches and brush drag | Canal: ripple fans and wind ripples |
| Teak boards: nail pairs, grain and knots | Paddy: cut stubble and grass tufts |
| Clay tiles: overlapping lips and drainage channels | Leaf: branching vein ladders |
| Wetbound road: stone, repairs and cracks | Galvanized tin: grooves and fixings |

Each 256-pixel plate has an 8-pixel repeat gutter. The compatibility shader
samples metre-projected UVs with explicit derivatives. UV2 chooses the plate;
the village uses one opaque draw plus one unshaded draw for lights. Its route
and building collision remain separate from the art.
