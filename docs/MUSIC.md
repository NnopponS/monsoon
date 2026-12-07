# Music session · Before the First Ferry

A small ensemble for the playable village, not a trailer orchestra. A four-note wooden motif and a flute leave space for rain, the cassette and the warning bell. The arrangement brief asks for ranat ek and khlui colors; the recording is generated, not a field recording or a performance by Thai musicians.

## Session and provenance

- Original caption, no reference audio, no lyrics taken from another work.
- Model: [ACE-Step 1.5 Turbo](https://github.com/ACE-Music/ACE-Step-1.5), using the project's [C++/GGML companion](https://github.com/ACE-Music/acestep.vst3/tree/b04bf8aec9be3bdd220050a0cc1c68d045b3b798) rather than an inference API. Code and original model card are MIT-licensed. Model weights and inference tools are not shipped with the game.
- Quantized [model pack](https://huggingface.co/Serveurperso/ACE-Step-1.5-GGUF). The three downloaded files were checked against their published SHA-256s:

| Input | SHA-256 |
| --- | --- |
| acestep-v15-turbo-Q4_K_M.gguf | 55b4d8514850f3d0f82536f37e99673aaf48df802b5ae5b153eea32a2e2daa5e |
| Qwen3-Embedding-0.6B-Q8_0.gguf | 972f23255e46adfe744a0eb9a0039f3c63988f65753b0968d776e8b27168c321 |
| vae-BF16.gguf | 0599862ac5d15cd308e1d2e368373aea6c02e25ebd1737ad4a4562a0901b0ef8 |

## Reproduce the session

Save this JSON as `cue.json`. Use local weights only; no game data leaves the machine.

```json
{
  "caption": "Original instrumental nocturne for a fictional Thai riverside town just before a monsoon. Four low, softly struck notes on a wooden ranat ek answer a breathy khlui flute. The motif passes between them, with plenty of space; muted hand drum and rubbed gong mark an unhurried 72 bpm in four. Fingerworn wood, dark open fifths, close acoustic recording and restrained low strings. Quiet pulse, small melodic shifts, no crescendo. Only instrumental music; no voice, speech, weather or sound effects.",
  "lyrics": "[Instrumental]",
  "bpm": 72, "duration": 40, "keyscale": "D minor", "timesignature": "4",
  "vocal_language": "unknown", "seed": 200411, "batch_size": 1,
  "inference_steps": 8, "guidance_scale": 1.0, "shift": 3.0
}
```

Build only the CPU synthesizer from the pinned revision (C++17 and CMake). In this example `weights/` contains the three verified files from the table:

```sh
git clone --recursive https://github.com/ACE-Music/acestep.vst3.git ace-engine
git -C ace-engine checkout b04bf8aec9be3bdd220050a0cc1c68d045b3b798
git -C ace-engine submodule update --init --recursive
cmake -S ace-engine -B build -DCMAKE_BUILD_TYPE=Release -DGGML_CUDA=OFF -DGGML_METAL=OFF -DGGML_BLAS=OFF
cmake --build build --target ace-synth -j3
build/ace-synth --request cue.json \
  --embedding weights/Qwen3-Embedding-0.6B-Q8_0.gguf \
  --dit weights/acestep-v15-turbo-Q4_K_M.gguf \
  --vae weights/vae-BF16.gguf --vae-chunk 96 --vae-overlap 24 --wav
```

The output is `cue0.wav`. Different CPU builds may produce slightly different samples despite the fixed seed. The public demo was not the source of this recording.

## Deliverable and checks

[Before the First Ferry (MP3)](../audio/music-monsoon.mp3) is the actual locally generated recording, not a demo excerpt or a synthesized stand-in. The CPU render returned 1,920,000 stereo frames at 48 kHz in 342.3 seconds. SHA-256 of the raw WAV: `4efc843b9ef79360237da5104da254b49da34159ba053712b79e89ce649724a3`.

For the production loop, we retained raw frames 0–1,492,799, omitted the near-silent tail, and blended the first 14,400 frames into the last 14,400 with a smoothstep curve. The new beginning is raw frame 14,400. The only gain change is a fixed −2.0 dB. The resulting arrangement is 30.80 seconds, not the 40-second generation target. LAME stereo MP3 at 160 kb/s keeps the asset at 617,420 bytes; the file header includes 40 ms of encoder padding.

| Delivery measurement | Result |
| --- | --- |
| Full MP3 decode | 48,000 Hz, stereo, 1,478,400 frames per channel |
| Integrated loudness / range | −20.9 LUFS / 6.9 LU |
| True peak | −2.5 dBTP |
| MP3 SHA-256 | `3e790c65dade9875740a34f99e5231cdffdd94cc95d775be6c9374d40c7acb58` |

Energy, finite samples, headroom and decoding were verified. Instrument names describe the intended timbres, not independently verified identification. Device-speaker listening and the game's interactive mix are separate checks.
