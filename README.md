<p align="center">
  <img src="docs/media/monsoon-logo.png" alt="MONSOON: มรสุม — เสียงจากอีกฝั่ง" width="960">
</p>

# MONSOON: Voices Across the Water · มรสุม: เสียงจากอีกฝั่ง

[Play MONSOON on GitHub Pages](https://nnoppons.github.io/monsoon/)

This public playtest includes the four original endings and an experimental Field Radio co-op lobby. The hidden ending and cross-network co-op are still being checked.

A new 3D first-person roguelike RPG build in Godot 4, not the old Canvas alpha. Explore a compact open Thai village set in 2004, follow four trails in any order, and restore a river warning network. Nobody needs an account. The recorder's fictional pulse disrupts nonhuman spectral echoes.

## Play

Open `project.godot` in Godot 4 Compatibility and press **F6** only for the main scene, or **F5** to run the project. Verified engine build and web templates are listed in the release report. A packaged Web export must be served over **HTTP**; it does not work by opening its HTML over file://. For a local Web copy, run `python -m http.server 8000` inside the exported folder and open `http://localhost:8000/`. The Pages workflow publishes a single-thread WebGL 2/WebAssembly export without cross-origin-isolation headers.

- **WASD/arrow keys** move and rotate; **mouse** looks; **Shift** dashes and **Space** jumps.
- **F / left click** uses resonance; **E** interacts.
- **M** opens the village map; **K** opens skills; **Esc** pauses. Touch HUD has movement, view and action controls on compatible devices.
- Restore four sites in any order, then face three waves on the canal landing. Endings focus on the villagers' choice of how to share their own memory.
- **Resonance**, **Wayfarer** and **Warden** each branch through prerequisite upgrades. Loot and enemy combinations are seeded. A new night resets the run; banked tape fragments can buy **Legacy** upgrades. Local save/resume preserves active progress.

## Development references

- [Godot Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- [OhMyGame workflow and playtest integration](docs/PRODUCTION_GUIDE.md)
- [Build evidence and limitations](docs/STATUS.md)
- [Asset provenance](docs/PRODUCTION_GUIDE.md)
- [Recorded sound effects and field recording credits](docs/PRODUCTION_GUIDE.md)
- [Additional soundtrack music and credits](docs/PRODUCTION_GUIDE.md)

This is a first playable Godot milestone, not an AAA release or a verified one-hour campaign. Most of the world art is original low-poly work, and combat is currently organized around four sites, optional caches and the finale.
