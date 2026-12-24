# MONSOON · Credits

## Creators

- **Worapon Sangsasri (NnopponS)**: project creator, story direction, and game design.
- **Dot**: development collaboration, modeling, and playtest work on the rebuild.

## Third-party notices

These are license acknowledgments, not additional creator credits.

- **Godot Engine**, used for the game runtime. [MIT license](https://godotengine.org/license/).
- **Waree**, bundled for Thai UI and subtitles. The distribution notice is [COPYRIGHT-Waree.txt](../assets/fonts/COPYRIGHT-Waree.txt). Upstream: [Thai Linux Working Group Fonts](https://github.com/tlwg/fonts-tlwg).
- **Norasi, TlwgTypewriter, and Laksaman**, bundled for editorial headings, official ledger typewriter copy, and clean Thai UI body text. The distribution notice is [COPYRIGHT-TLWG.txt](../assets/fonts/COPYRIGHT-TLWG.txt). Upstream: [Thai Linux Working Group Fonts](https://github.com/tlwg/fonts-tlwg).
- **TLWG typefaces Loma, Norasi, Garuda, and Purisa** informed the baked lettering on original market signs and price cards. Their font binaries are not included in those mesh assets. [Upstream notices](https://github.com/tlwg/fonts-tlwg/blob/master/COPYING).
- **POSTAL: Brain Damaged** is a visual study reference only. This build contains no asset extracted from that game.

- **M05 dock bell**: [“Striking a bell 15 cm large” by stephan](https://commons.wikimedia.org/wiki/File:Striking_a_bell_15cm_large.ogg), recorded for PDSounds and dedicated to the public domain. One strike cropped to 3.2 seconds, downmixed to mono, with short edge fades and gain adjustment. Not represented as a Thai field recording.

- **MONSOON menu logo:** original logo already published in the project's [public README](https://github.com/NnopponS/monsoon/blob/94c78f27ba6939f889ac8bfe13c573b9f3fdd5b7/docs/media/monsoon-logo.png); reused in the Godot menu. The supplied visual reference was used for framing and focus styling, not embedded as a game asset.

- **Blender 4.0.2** (GPLv3), used offline via headless Python scripts (`tools/blender_unify/`) to sculpt the unified ghost cast and unify/decimate buildings, CC0 props, and flora into the same stylized hand-painted palette. Master `.blend` files are archived in `art/blender_unified/`. Previously bundled unowned high-detail third-party ghost assets (`belle.glb`, `g03_drowned_stepsire.glb`, and orphaned `T_Belle*`/`T_Ratri*`/`T_Chan*` textures) were completely removed and replaced.
- **MONSOON Open-Source Voice Studio** (`tools/voice_studio/`): [edge-tts](https://github.com/rany2/edge-tts) neural synthesis, [Praat / Parselmouth](https://github.com/YannickJadoul/Parselmouth) formant & pitch sculpting, [Pedalboard](https://github.com/spotify/pedalboard) diegetic EQ/reverb/grit processing, [SciPy](https://scipy.org/) / [NumPy](https://numpy.org/) / [SoundFile](https://github.com/bastibe/python-soundfile), and [FFmpeg](https://ffmpeg.org/) (`ebur128` 2-pass loudness mastering to `-16.0 LUFS`, `32 kHz` mono Ogg Vorbis `-q:a 2`).
