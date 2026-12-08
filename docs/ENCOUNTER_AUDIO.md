# Ambush sound sources

The ambush uses three concise equipment, contact, and approach cues. These are edited field sounds; there is no voice, gunshot recording, new background loop, or loud surprise music.

| Cue | Material and verified provenance |
| --- | --- |
| `signal_cast` | Dry wood, a 93 ms band-limited slice of radio interference, and pitched sheet metal. |
| `signal_hit` | Wood and sheet metal. |
| `threat_scrape` | Lower, softened wood knocks and sheet metal with a pause between knocks. |

- Wood: RutgerMuller, [Wood_Knocks_Muffled_1.aif](https://freesound.org/people/RutgerMuller/sounds/104002/), **CC0**, preview ID `fs-104002`.
- Radio: Spectrm, [Radio_Interference.aif](https://freesound.org/people/Spectrm/sounds/154949/), **CC0**, preview ID `fs-154949`.
- Sheet metal: Stereo Surgeon, [Metal Sheet Hit](https://freesound.org/people/Stereo%20Surgeon/sounds/262516/), **CC0**, reused from the existing [field recording set](FIELD_AUDIO.md).

We retrieved the first two from the [public no-key Lots of Sounds sample API](https://github.com/lotsofsounds/free-sound-effects-api) after separately checking the creators’ listings. Its [CC0 catalog policy](https://www.lotsofsounds.com/license) allows editing and redistribution. The authenticated full-download endpoint returned HTTP 401; we used only the documented public preview endpoint and did not create an account or supply credentials. Temporary signed links are not retained in the repository. No game runtime network dependency was added. Only short edited mono WAVs ship.

To re-render: put both preview MP3s (filenames `104002.preview.mp3` and `154949.preview.mp3`) and the existing `metal.recording.mp3` in one folder, then use `python tools/render_encounter_foley.py /path/to/stems audio/encounter` with NumPy, SciPy and ffmpeg.
