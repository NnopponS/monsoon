# Village music

`audio/music-monsoon.mp3` is now a production edit of **“Eastern Thought” by Kevin MacLeod**, an acoustic/world instrumental recording built around strings, hand percussion, metals and guqin/gong colors. It replaces the previous locally generated ACE-Step loop. The generated cue and its reproducibility notes are no longer part of the shipping audio.

The selection is deliberate: a small, darkly relaxed Eastern acoustic ensemble sits under rain and cassette foley without turning the village into a trailer mix. Its modal color leaves enough ambiguity for the investigation, while the hand-played instruments avoid the uniform synthetic texture players associate with generated game music. It is not represented as a recording of Thai musicians, but its instrumentation is much closer to the riverside nocturne brief than a bright medieval village loop.

## Source and license

- Canonical attribution: [“Eastern Thought” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100682), incompetech.com.
- Verified redistribution copy: [Eastern Thought (ISRC USUAN1100682).mp3](https://commons.wikimedia.org/wiki/File:Eastern_Thought_(ISRC_USUAN1100682).mp3) on Wikimedia Commons.
- License: [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/).

Required credit line:

> “Eastern Thought” Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0.

## Production edit

`tools/render_aaa_audio.py` downloads the verified Commons copy, decodes it to 44.1 kHz stereo floating-point PCM, keeps a 120-second opening loop, crossfades the loop seam for 3.4 seconds with an equal-power curve, RMS-matches it against the other score cues, and encodes a 192 kb/s stereo MP3. The music is loop-enabled by `src/systems/atmosphere.gd`; the `.import` file remains non-looping because Godot import metadata is not the runtime loop control.

No model inference, runtime synthesis, speech, or network access is used by the game. The other cinematic score cues and their edits are documented in [SCORE_TRACKS.md](SCORE_TRACKS.md).
