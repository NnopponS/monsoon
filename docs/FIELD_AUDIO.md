# MONSOON field recordings

This pass uses recorded source material. The editing script trims, filters, crossfades and layers existing recordings; it does not generate waveforms or speech. These recordings are not represented as having been made in Thailand. The game still uses text subtitles and no voice acting.

- Outdoor rain: [Rain.ogg](https://commons.wikimedia.org/wiki/File:Rain.ogg) by ジダネ, dedicated to the public domain.
- Rain on the shed roof: [MrFossy, Indoors_Shed_RainOnTinRoof_01](https://freesound.org/people/MrFossy/sounds/521773/), CC0.
- Water under boards: [Alex_hears_things, Small Boat Wake on River lapping under Wooden Boardwalk](https://freesound.org/people/Alex_hears_things/sounds/758858/), CC0.
- Wet footfalls: [Alex_hears_things, MUDDY AND WET FOOTSTEPS](https://freesound.org/people/Alex_hears_things/sounds/376809/), CC0.
- Plank footfalls: [Fission9, Hiking Boot Footsteps on Wooden Planks](https://freesound.org/people/Fission9/sounds/521589/), CC0.
- Gravel footfalls: [felix.blume, Footsteps walking with sneakers on dirt gravel pathway](https://freesound.org/people/felix.blume/sounds/705738/), CC0.
- Deck mechanism and buttons: [Nekkowe, Tape Deck Buttons and Switches](https://freesound.org/people/Nekkowe/sounds/403247/) and [OneKellyOrdered, Casio AS-51R Cassette Player Playing](https://freesound.org/people/OneKellyOrdered/sounds/624636/), CC0.
- Metal impacts and sheet thunder: [Stereo Surgeon, Metal Sheet Hit](https://freesound.org/people/Stereo%20Surgeon/sounds/262516/) and [lmbubec, Rolling Thunder B](https://freesound.org/people/lmbubec/sounds/119789/), CC0.

All Freesound contributions above were edited from publicly served audio previews of the recordings. [CC0 terms](https://creativecommons.org/publicdomain/zero/1.0/). The separate original [instrumental score](MUSIC.md) is not presented as a field recording.

## Listening perspective and equipment

Open ground carries irregular showers over distant recorded roof taps. The roof scene uses a quieter, muffled recording; canal water plays without an artificial overlay of continuous rain. Dialogue and close inspection reduce the weather bus by 9 dB and the music by 5.5 dB; close-up equipment and encounter cues remain on their own path. No voices were added.

The selector detent and the two-stage battery catch are original **designed** sounds, not field recordings. Their short material impacts were rendered offline with Stephen Lavelle’s [Bfxr2](https://github.com/increpare/bfxr2/tree/90adc72618d38a2e7ffc8a84f689653cb2191632), the JavaScript successor linked by his [original Bfxr project](https://github.com/increpare/bfxr). No generator, runtime oscillator, or upstream program code ships in the game. To render the two WAVs again: `node tools/render_kit_foley.cjs /path/to/bfxr2` (use the revision linked above). To recut the three weather beds from the original source files: `python tools/edit_field_recordings.py /path/to/recordings --beds-only`.

For the in-engine audio regression, run `godot --headless --audio-driver Dummy --script res://tests/listening_mix.gd` **without** fixed FPS: the capture verifies the real audio mix and advances in wall-clock time. This does not substitute for listening on physical speakers.
