# MONSOON production field audio

The current pass replaces the thin early edits and the two Bfxr-style kit cues with layered production audio cut from recorded material and curated CC0 sound-design samples. `tools/render_aaa_audio.py` performs the render offline: decode to 44.1 kHz stereo PCM, filter, select real transients, layer, fade, crossfade loop seams, RMS/peak-match, then encode. It does not synthesize tones at runtime, call a generation provider, or add a game network dependency.

## Source library

All short effects and ambience sources below were resolved through the public no-key [Lots of Sounds sample API](https://github.com/lotsofsounds/free-sound-effects-api). The service describes the sample catalog as CC0; see its [license](https://www.lotsofsounds.com/license). The `fs-<number>` IDs are stable catalog identifiers and correspond to public Freesound source recordings. Temporary signed stream URLs are not stored in the repository.

| Use in game | Source samples |
| --- | --- |
| Open rain, sheltered roof rain | `fs-161705` Indoor Rainstorm; `fs-238012` Rain With Drips; `fs-21189` Rain On Roof Loop |
| Canal bed and frogs/insects | `fs-459812` Side Stream to Canal; `fs-169620` Frognight Australia Fieldrecording |
| Footsteps | `fs-352870` Footsteps Dirt Gravel; `fs-155345` Wooden Floor Footsteps; `fs-730197` Mudstep Footsteps |
| Cassette, selector and door mechanics | `fs-621905` Cassette Player Buttons; `fs-662965` Cassette Tape Rewind; `fs-263802` On Off Switch Click; `fs-830497` Interior Door Opening Closing; `fs-532787` School Door Metal Latch; `fs-275307` Camera Shutter Hit |
| Interface and clue feedback | `fs-171697` Menu Selection Click; `fs-686543` Error UI Button Sound; `fs-877981` Magic Sparkle Whoosh |
| Radio, pulse and signal texture | `fs-47646` End Radio Transmission; `fs-154949` Radio Interference Static |
| Movement and encounter weight | `fs-332003` Dynamic Whoosh; `fs-351256` Deep Transition Whoosh; `fs-177242` Cinematic Impact Boom; `fs-648536` Cinematic Woosh Impact; `fs-127148` Trash Lid Metal Thud; `fs-391752` Metal Foley Scrapes Sand Paper; `fs-233370` Suspense Sting A; `fs-128497` Distant Thunder |

## Mix and editing direction

- The rain bed is a 33-second stereo loop with irregular recorded roof detail, not a noise oscillator.
- The roof/eave bed is a separate 24-second perspective so interior traversal does not sound like the outdoor bed with a filter only.
- The canal bed is a 39-second water loop with a restrained frog/insect layer; it deliberately leaves space for close radio and equipment sounds.
- Footsteps are real recorded footfalls. Three distinct transient selections ship for stone/gravel, wood and mud, with runtime pitch variation still applied by `atmosphere.gd`.
- `gear_select` and `cell_seated` are now layered mechanical WAVs made from camera, cassette, latch and metal contact recordings. The Bfxr kit render script remains in `tools/` only as historical reference and is not used for the shipping files.
- Encounter cues use real radio, metal, thunder, scrape and impact material. They are intentionally short so positional voice tests can verify directionality and so warnings remain readable under the score.
- Legacy root MP3s are retained only for compatibility. They are now 44.1 kHz stereo 192 kb/s exports of the corresponding production cues rather than the former 24 kHz mono files.

## Reproduce

```sh
python tools/render_aaa_audio.py
```

The script requires Python, NumPy and ffmpeg. Downloaded source copies go in `.devin/tmp-aaa-audio-materials/`, which is scratch and can be deleted after rendering. Output assets are written in place under `audio/`.

For the in-engine audio regressions, use the local Godot binary:

```sh
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/listening_mix.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/encounter_audio.gd
```

Do not use fixed FPS for those two capture tests; the software mixer advances in wall-clock time. Automated peaks do not substitute for listening on physical speakers.
