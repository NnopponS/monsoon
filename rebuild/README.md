# MONSOON · มรสุม: เสียงจากอีกฝั่ง

A development checkpoint of the new Godot project set in fictional **บ้านคลองตาล**, central Thailand, October 2547 (2004). The public MONSOON site is not running this project yet.

**Created by Worapon Sangsasri (NnopponS) and Dot.** See [credits and license notices](docs/CREDITS.md).

## Play this checkpoint

Open this directory in Godot 4.7.2 and run the main scene. The opening leads to the market: open the shutter, meet Aunt Mali, inspect and compare the three contradictory records, decide how to handle the evidence, help release the spirit, then meet the team at the dock. Mouse and keyboard: WASD to move, mouse to look, E to interact, Esc to release the pointer.

This revision is the **solo market chapter**, not the complete campaign or online multiplayer release. Independent campaign-logic tests are not a replacement for playing all story scenes. The other regions, final endings, the newer building-scale pass, and new horror art are not claimed as integrated here.

## Verification

From this directory (after asset import):

```sh
godot --headless --editor --import
godot --headless -s tests/chapter_flow.gd
godot --headless -s tests/walkthrough.gd
godot --headless -s tests/campaign_graph.gd
```

The main GitHub Pages deployment still builds from the repository's unchanged `main` branch.
