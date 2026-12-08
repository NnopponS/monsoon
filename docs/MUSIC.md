# Village music

`audio/music-monsoon.mp3` is now a production edit of **“Thatched Villagers” by Kevin MacLeod**, an acoustic instrumental recording with guitar, recorder, percussion and dulcimer. It replaces the previous locally generated ACE-Step loop. The generated cue and its reproducibility notes are no longer part of the shipping audio.

The selection is deliberate: a small acoustic ensemble sits under rain and cassette foley without turning the village into a trailer mix. Its Dorian/modal color leaves enough ambiguity for the investigation, while the hand-played instruments avoid the uniform synthetic texture players associate with generated game music.

## Source and license

- Canonical attribution: [“Thatched Villagers” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100720), incompetech.com.
- Verified redistribution copy: [Kevin MacLeod - Thatched Villagers.ogg](https://commons.wikimedia.org/wiki/File:Kevin_MacLeod_-_Thatched_Villagers.ogg) on Wikimedia Commons.
- License: [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/).

Required credit line:

> “Thatched Villagers” Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0.

## Production edit

`tools/render_aaa_audio.py` downloads the verified Commons copy, decodes it to 44.1 kHz stereo floating-point PCM, keeps a 96-second opening loop, crossfades the loop seam for 3.2 seconds with an equal-power curve, RMS-matches it against the other score cues, and encodes a 192 kb/s stereo MP3. The music is loop-enabled by `src/systems/atmosphere.gd`; the `.import` file remains non-looping because Godot import metadata is not the runtime loop control.

No model inference, runtime synthesis, speech, or network access is used by the game. The other cinematic score cues and their edits are documented in [SCORE_TRACKS.md](SCORE_TRACKS.md).
