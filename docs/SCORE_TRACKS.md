# Production score tracks

The current score uses recorded instrumental performances by **Kevin MacLeod (Incompetech)**. They replace the earlier low-sample-rate score edits and the locally generated village loop. The tracks are licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/); attribution is required for the music, not for the game's code or other audio.

The production renders are edited excerpts: gain-matched, resampled to 44.1 kHz stereo, loop-seam crossfaded where noted, and encoded for the Godot build. Reproduce them with `python tools/render_aaa_audio.py`; the script downloads the verified source copies listed below and performs only offline editing.

| Game cue | Recording and attribution | Verified source copy | Production edit |
| --- | --- | --- | --- |
| Village / play — `audio/music-monsoon.mp3` | “Thatched Villagers” — Kevin MacLeod | [Wikimedia Commons Ogg](https://commons.wikimedia.org/wiki/File:Kevin_MacLeod_-_Thatched_Villagers.ogg) | 96-second loop from the opening; 3.2-second equal-power loop seam; RMS-matched; 192 kb/s MP3. |
| Exploration — `audio/scorepack/explore.ogg` | [“Atlantean Twilight” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100322) | [Wikimedia Commons MP3](https://commons.wikimedia.org/wiki/File:Atlantean_Twilight_(ISRC_USUAN1100322).mp3) | Excerpt at 0:04, 96 seconds; 3.8-second equal-power loop seam. |
| Tension — `audio/scorepack/tension.ogg` | [“Drums of the Deep” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1400021) | [Wikimedia Commons MP3](https://commons.wikimedia.org/wiki/File:Drums_of_the_Deep_(ISRC_USUAN1400021).mp3) | Excerpt at 0:18, 120 seconds; 3.0-second equal-power loop seam. The tempo-aligned length preserves the percussion cycle. |
| Boss — `audio/scorepack/boss.ogg` | [“The Descent” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1200094) | [Wikimedia Commons Ogg](https://commons.wikimedia.org/wiki/File:The_Descent_by_Kevin_MacLeod.ogg) | Excerpt at 0:18, 120 seconds; 3.0-second equal-power loop seam. The tempo-aligned length preserves the 103 BPM cycle. |
| Ending — `audio/scorepack/ending.ogg` | [“Despair and Triumph” — Kevin MacLeod](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1400012) | [Wikimedia Commons MP3](https://commons.wikimedia.org/wiki/File:Despair_and_Triumph_(ISRC_USUAN1400012).mp3) | Excerpt at 1:22, 126 seconds; 1.2-second fade in and 5.5-second fade out. Play once. |

Credit line for distribution materials:

> “Thatched Villagers”, “Atlantean Twilight”, “Drums of the Deep”, “The Descent” and “Despair and Triumph” by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0.

The Commons copies are redistribution copies of the Incompetech recordings. The Incompetech pages above are the canonical attribution pages where available.
