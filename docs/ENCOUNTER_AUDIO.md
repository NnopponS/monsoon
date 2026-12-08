# Ambush sound sources

The ambush uses three concise equipment, contact and approach cues. They are layered offline from CC0 recorded/designed source samples; there is no voice, gunshot recording, new background loop or loud surprise music.

| Cue | Current material |
| --- | --- |
| `signal_cast` | Cassette mechanism, radio transmission squelch and a short interference tail. |
| `signal_hit` | Cinematic impact front, a restrained metal thud and a short radio confirmation. |
| `threat_scrape` | Metal foley scrape with pitched distant thunder and a low interference shadow. |

The sources are part of the production CC0 sample set documented in [FIELD_AUDIO.md](FIELD_AUDIO.md): cassette buttons, radio interference, radio squelch, metal thud, metal scrape, cinematic impact and distant thunder. They are edited and redistributed under the CC0 terms of the catalog. No credential or paid provider is used.

`tools/render_encounter_foley.py` documents the earlier SciPy-based two-source edit and is kept for historical comparison. The shipping WAVs are rendered by:

```sh
python tools/render_aaa_audio.py
```

The output remains mono-compatible, short, and locally stored in `audio/encounter/`; the game never downloads audio at runtime. Validate directionality, peak level and captions with:

```sh
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/encounter_audio.gd
```
