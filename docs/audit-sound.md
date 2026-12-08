# MONSOON sound-design audit

Date: 2026-12-08. Scope: runtime sound architecture, event coverage, shipped asset inventory, mixing, provenance, and the production render pipeline. This audit is read-only apart from this report; no game, test, import, or tool file was changed. Measurements below come from the files currently in `audio/` (`ffprobe`/`ffmpeg` inspection); code citations use the current working tree.

## Executive summary

MONSOON already has a real production-audio foundation rather than a placeholder-only pass: recorded and layered weather beds, three surface footstep sets, mechanical kit foley, positional mono encounter cues, and a licensed five-cue Kevin MacLeod score. The engine layer is small and understandable, with lazy/boot-sliced decoding, bounded voice pools, positional boss warnings, crossfaded music, and Thai/English captions. The documented test harness (`tests/field_audio.gd`, `tests/score_rules.gd`, `tests/listening_mix.gd`, `tests/encounter_audio.gd`) is unusually good for a small Godot project.

The sound design is nevertheless thin at the moment of play. The largest practical problems are:

1. **Combat is under-voiced.** Ordinary enemies have visual telegraphs but no warning sound; only the final boss emits positional telegraph audio. A normal pulse hit reuses the long `shadow` tape-distortion cue at `-20 dB`; the purpose-built `signal_hit` is heard only in the optional far-shore overload loop. Player damage, enemy defeat, and death all reuse unrelated or absent cues.
2. **One-shot semantics are overloaded.** `open` means receiver power, camp rest, door use, lamp use, and finale-wave start; `clue` means evidence, purchase, enemy death, and generic reward; `shadow` means both player injury and hit confirmation. The player cannot learn a reliable audio grammar from these cues.
3. **UI navigation is mostly silent.** There are success/failure sounds in a few flows, but no common hover/move/confirm/back/open/close language. Many invalid actions return silently. This is especially noticeable in the gear wheel, pause/map/help screens, and shop/narrative navigation before an action commits.
4. **The rain world is static despite dynamic visuals.** Visual rain amount falls from `0.76` to `0.19` as dawn approaches (`src/systems/weather.gd:171`, `:186`), while the audio is one of three fixed loops selected by zone. Canal water replaces rain rather than layering with it, frogs are baked into the canal loop, and there are no randomized thunder, drip, runoff, gust, or wildlife one-shots.
5. **The shipped payload carries 1.645 MiB of unreachable legacy MP3s.** Twelve are renderer-generated duplicates of `audio/field/` cues; `frog.mp3` and `score.mp3` have no runtime key at all. That is about 11.7% of the 14.052 MiB media payload.
6. **Looping beds and music have deliberate edge fades.** `looped()` applies a correct equal-power loop crossfade and then applies a 25 ms fade-in and 60 ms fade-out to the whole loop (`tools/render_aaa_audio.py:209-218`). The second fade defeats seamlessness: every loop boundary dips toward silence. The deterministic fade is the primary evidence; spot measurements are consistent with it (`music-monsoon.mp3` end-100 ms RMS ≈0.0169 versus ≈0.0604 in a mid-file 1s window; `tension.ogg` ≈0.0173 versus ≈0.0706). Mid-file RMS varies with musical content, so this should be enforced by a loop-edge regression rather than eyeballed from one pair of windows.

**Overall verdict:** asset quality is no longer the blocker. The next sound pass should prioritize coverage, semantics, dynamic layering, bus/control architecture, loop-boundary cleanup, and payload hygiene before buying or recording more source material.

---

## 1. Complete shipped audio inventory

Sizes are exact bytes from the working tree. Durations/codec/channel counts were measured with `ffprobe`. Every media file also has a Godot `.import` sidecar; there are 49 media files and 49 `.import` files. The `.import` sidecars add 19,118 bytes and are not counted in media totals below.

### 1.1 Totals

| group | files | bytes | MiB | status |
|---|---:|---:|---:|---|
| `audio/field/` production Ogg effects/beds/steps | 25 | 2,283,692 | 2.178 | all registered in `FIELD_KEYS` |
| `audio/kit/` production WAV kit foley | 2 | 98,058 | 0.094 | all registered in `KIT_KEYS` |
| `audio/encounter/` production WAV positional combat foley | 3 | 186,336 | 0.178 | all registered in `ENCOUNTER_KEYS`, but two uses are very narrow |
| `audio/scorepack/` production Ogg score | 4 | 7,560,180 | 7.210 | all reachable through mood mapping |
| `audio/music-monsoon.mp3` production village score | 1 | 2,881,453 | 2.748 | referenced as key `monsoon` |
| legacy root MP3s | 14 | 1,725,305 | 1.645 | unreachable/orphaned in current runtime |
| **all media** | **49** | **14,735,024** | **14.052** | |

### 1.2 Root `audio/`

| file | bytes | duration | codec/ch | audit status |
|---|---:|---:|---|---|
| `audio/music-monsoon.mp3` | 2,881,453 | 120.000s | mp3/stereo | **referenced production score** |
| `audio/cassette.mp3` | 35,151 | 1.390s | mp3/stereo | orphaned duplicate of `field/cassette.ogg` |
| `audio/clue.mp3` | 10,074 | 0.362s | mp3/stereo | orphaned duplicate of `field/clue.ogg` |
| `audio/dash.mp3` | 18,851 | 0.726s | mp3/stereo | orphaned duplicate of `field/dash.ogg` |
| `audio/deny.mp3` | 13,835 | 0.512s | mp3/stereo | orphaned duplicate of `field/deny.ogg` |
| `audio/end.mp3` | 114,145 | 4.700s | mp3/stereo | orphaned duplicate of `field/end.ogg` |
| `audio/frog.mp3` | 433,884 | 18.000s | mp3/stereo | orphaned legacy ambience; no runtime `frog` clip file |
| `audio/open.mp3` | 25,747 | 0.997s | mp3/stereo | orphaned duplicate of `field/open.ogg` |
| `audio/pulse.mp3` | 18,224 | 0.682s | mp3/stereo | orphaned duplicate of `field/pulse.ogg` |
| `audio/rain.mp3` | 793,747 | 33.000s | mp3/stereo | orphaned duplicate of `field/rain.ogg` |
| `audio/reveal.mp3` | 80,918 | 3.300s | mp3/stereo | orphaned duplicate of `field/reveal.ogg` |
| `audio/score.mp3` | 44,555 | 1.800s | mp3/stereo | orphaned legacy cue; no runtime `score` clip key |
| `audio/shadow.mp3` | 116,653 | 4.800s | mp3/stereo | orphaned duplicate of `field/shadow.ogg` |
| `audio/step-gravel0.mp3` | 10,074 | 0.357s | mp3/stereo | orphaned duplicate of `field/step_stone0.ogg` under a legacy name |
| `audio/switch.mp3` | 9,447 | 0.317s | mp3/stereo | orphaned duplicate of `field/switch.ogg` |

The renderer itself proves the duplicate relationship: `render_legacy_mp3s()` loads the field Ogg and re-encodes it as the root MP3 for all twelve duplicate names (`tools/render_aaa_audio.py:369-376`), then separately creates legacy `frog.mp3` and `score.mp3` (`:377-381`).

### 1.3 `audio/field/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `boss_breath.ogg` | 54,825 | 3.900s | vorbis/stereo | boss phase-change positional cue |
| `boss_ring.ogg` | 51,297 | 3.200s | vorbis/stereo | boss ring-telegraph positional cue |
| `boss_rush.ogg` | 43,250 | 3.000s | vorbis/stereo | boss non-ring telegraph positional cue |
| `canal.ogg` | 750,752 | 39.000s | vorbis/stereo | canal weather/water bed |
| `cassette.ogg` | 22,330 | 1.390s | vorbis/stereo | cassette/tape beats, sentinel counter cue |
| `clue.ogg` | 9,620 | 0.365s | vorbis/stereo | evidence/reward/purchase/enemy-defeat reuse |
| `dash.ogg` | 16,766 | 0.729s | vorbis/stereo | player dash |
| `deny.ogg` | 10,330 | 0.515s | vorbis/stereo | salvage mistake and repeated/invalid station |
| `end.ogg` | 72,003 | 4.700s | vorbis/stereo | ending cue |
| `open.ogg` | 20,911 | 1.000s | vorbis/stereo | receiver/camp/door/lamp/finale reuse |
| `pulse.ogg` | 16,532 | 0.680s | vorbis/stereo | normal player pulse cast |
| `rain.ogg` | 551,366 | 33.000s | vorbis/stereo | outdoor rain bed |
| `rain_eave.ogg` | 422,676 | 24.000s | vorbis/stereo | sheltered/eave rain bed |
| `reveal.ogg` | 58,029 | 3.300s | vorbis/stereo | site-clear/reward reveal |
| `shadow.ogg` | 76,047 | 4.800s | vorbis/stereo | player damage and normal hit-confirm reuse |
| `step_mud0.ogg` | 12,490 | 0.400s | vorbis/stereo | mud footstep variant 0 |
| `step_mud1.ogg` | 11,963 | 0.400s | vorbis/stereo | mud footstep variant 1 |
| `step_mud2.ogg` | 11,802 | 0.400s | vorbis/stereo | mud footstep variant 2 |
| `step_stone0.ogg` | 10,558 | 0.360s | vorbis/stereo | stone/road footstep variant 0 |
| `step_stone1.ogg` | 8,844 | 0.360s | vorbis/stereo | stone/road footstep variant 1 |
| `step_stone2.ogg` | 8,975 | 0.360s | vorbis/stereo | stone/road footstep variant 2 |
| `step_wood0.ogg` | 11,407 | 0.340s | vorbis/stereo | wood/board footstep variant 0 |
| `step_wood1.ogg` | 11,054 | 0.340s | vorbis/stereo | wood/board footstep variant 1 |
| `step_wood2.ogg` | 11,586 | 0.340s | vorbis/stereo | wood/board footstep variant 2 |
| `switch.ogg` | 8,279 | 0.320s | vorbis/stereo | switches/stations/purchases/salvage/cinematic tape clicks |

### 1.4 `audio/kit/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `cell_seated.wav` | 47,706 | 0.540s | pcm_s16le/mono | refit/cell completion (`src/core/main.gd:2293-2296`) |
| `gear_select.wav` | 50,352 | 0.570s | pcm_s16le/mono | tool equip confirmation (`src/core/main.gd:2020-2031`) |

### 1.5 `audio/encounter/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `signal_cast.wav` | 57,408 | 0.650s | pcm_s16le/mono | overload-loop cast only (`src/core/main.gd:1824-1828`) |
| `signal_hit.wav` | 65,346 | 0.740s | pcm_s16le/mono | overload-loop positional hit only (`src/systems/field_ambush.gd:124-132`) |
| `threat_scrape.wav` | 63,582 | 0.720s | pcm_s16le/mono | one positional reveal at wave 2 of the optional test loop (`src/systems/field_ambush.gd:100-107`) |

### 1.6 `audio/scorepack/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `boss.ogg` | 2,174,527 | 120.000s | vorbis/stereo | boss mood |
| `ending.ogg` | 1,882,498 | 126.000s | vorbis/stereo | ending, intentionally non-looping |
| `explore.ogg` | 1,624,032 | 96.000s | vorbis/stereo | exploration mood |
| `tension.ogg` | 1,879,123 | 120.000s | vorbis/stereo | combat mood |

---

## 2. Reference and orphan analysis

### 2.1 What the runtime can load

`src/systems/atmosphere.gd` is the only production clip registry. It maps:

- 25 `FIELD_KEYS` to `res://audio/field/<key>.ogg` (`src/systems/atmosphere.gd:13`, `:22-26`);
- `gear_select` and `cell_seated` to `audio/kit/*.wav` (`:7`, `:26-27`);
- `signal_cast`, `signal_hit`, `threat_scrape` to `audio/encounter/*.wav` (`:8`, `:28-29`);
- only the score key `monsoon` to a root MP3, `res://audio/music-monsoon.mp3` (`:30`);
- the four scorepack paths through `SCORE_FILE` (`:14`).

No root legacy MP3 has a registered runtime path. The compatibility alias in `bed()` maps a caller asking for `frog` to the already-registered `canal` scene (`:142-145`); it does **not** load `audio/frog.mp3`. Stale caption entries for `frog` and `step-gravel0` remain (`src/systems/captions.gd:13-14`), but those keys cannot produce the corresponding MP3s.

### 2.2 Production asset use

All 34 subdirectory production keys (25 field + 2 kit + 3 encounter + 4 scorepack) are technically referenced; the root `music-monsoon.mp3` is also referenced. File-level orphaning is therefore limited to the legacy root MP3s. However, "referenced" hides important narrowness and semantic mismatch:

| asset/key family | current reach | evidence |
|---|---|---|
| rain/eave/canal beds | selected every 0.13s from player zone | `src/core/main.gd:2312`; zone tests in `tests/field_audio.gd` |
| footsteps | `player.took_step` drives `sound.footstep(_step_surface(...))` | `src/core/main.gd:149-150`; step emission in `src/core/player.gd:237-241` |
| dash | direct cue at `-12 dB` | `src/core/main.gd:151` |
| pulse | normal cast at `-6 dB`; overload substitutes `signal_cast` at `-9 dB` | `src/core/main.gd:1824-1828` |
| signal_hit | only when the overload-loop feedback has a first target | `src/systems/field_ambush.gd:124-132` |
| threat_scrape | once at wave 2 of optional field loop | `src/systems/field_ambush.gd:100-107` |
| boss cues | only boss actors connect positional cues | `src/core/main.gd:1757-1764`; emission at `src/core/echo.gd:429` |
| sentinel cassette/switch | sentinel counter/lock only | `src/core/echo.gd:131-137`, `:208-210` |
| clue | evidence, ledger handling, shop purchase, area rewards, enemy defeat | examples: `src/core/main.gd:1403-1407`, `:1789`, `:2066-2068` |
| open | camp rest, restored receiver, finale wave, doors/lamps | `src/core/main.gd:1384-1388`, `:1561-1567`, `:1735`; `src/world/district_interiors.gd:448-451` |
| reveal | site cleared and co-op awards | `src/core/main.gd:1956-1960`; `src/systems/coop_game.gd:418` |
| switch | altar arming, district stations, salvage feedback, cinematics | `src/core/main.gd:1557-1559`, `:1948-1950`; `src/story/cinematic.gd:251-264` |
| cassette | tape-specific cinematic beats plus sentinel counter | `src/story/cinematic.gd:245`, `:333`, `:371`; `src/core/echo.gd:137` |
| deny | salvage wrong move and already-active/out-of-order district point | `src/core/main.gd:1522`, `:1942-1944` |
| end | ending cue | `src/core/main.gd:1885-1893` |
| gear_select / cell_seated | equip completion and cell refit completion only | `src/core/main.gd:2028-2031`, `:2293-2296` |
| scorepack | mood mapping play/explore/combat/boss/ending | `src/systems/atmosphere.gd:14-16`; selection at `src/core/main.gd:2313-2314` |

### 2.3 Dead or misleading cue metadata

`narrative_text.gd` stores per-clue cue metadata, including four cassette rows (`src/story/narrative_text.gd:31`, `:41`, `:61`, `:71`) and exposes it in the returned record (`:94-99`). Runtime `_read_narrative()` ignores that metadata: `ack` always plays `switch`, and every other narrative clue always plays `clue` (`src/core/main.gd:1617-1625`). This makes cassette use narrower than the narrative design implies.

The header comment in `atmosphere.gd` still describes "two offline Bfxr kit cues" (`src/systems/atmosphere.gd:3`), while `docs/FIELD_AUDIO.md:25` correctly says the shipping kit cues are layered mechanical WAVs and that the Bfxr script is historical. The comment is stale.

### 2.4 Legacy root MP3 duplication cost

| legacy file | bytes | production counterpart | counterpart bytes | evidence |
|---|---:|---|---:|---|
| `cassette.mp3` | 35,151 | `field/cassette.ogg` | 22,330 | renderer mapping `tools/render_aaa_audio.py:369-376` |
| `clue.mp3` | 10,074 | `field/clue.ogg` | 9,620 | same |
| `dash.mp3` | 18,851 | `field/dash.ogg` | 16,766 | same |
| `deny.mp3` | 13,835 | `field/deny.ogg` | 10,330 | same |
| `end.mp3` | 114,145 | `field/end.ogg` | 72,003 | same |
| `open.mp3` | 25,747 | `field/open.ogg` | 20,911 | same |
| `pulse.mp3` | 18,224 | `field/pulse.ogg` | 16,532 | same |
| `rain.mp3` | 793,747 | `field/rain.ogg` | 551,366 | same |
| `reveal.mp3` | 80,918 | `field/reveal.ogg` | 58,029 | same |
| `shadow.mp3` | 116,653 | `field/shadow.ogg` | 76,047 | same |
| `step-gravel0.mp3` | 10,074 | `field/step_stone0.ogg` | 10,558 | same; note legacy `gravel` name |
| `switch.mp3` | 9,447 | `field/switch.ogg` | 8,279 | same |
| `frog.mp3` | 433,884 | none as a file; frog material is baked into `field/canal.ogg` | — | `tools/render_aaa_audio.py:377-378`; runtime alias maps `frog` to `canal` |
| `score.mp3` | 44,555 | none | — | `tools/render_aaa_audio.py:379-381`; no `score` runtime key |
| **legacy total** | **1,725,305** | | | **1.645 MiB / 11.7% of media payload** |

---

## 3. Mixing and playback architecture

### 3.1 Bus layout and focus ducking

The engine creates two buses dynamically, `MonsoonWeather` and `MonsoonScore`, by growing the bus count and sending them to `Master` (`src/systems/atmosphere.gd:9-12`, `:77-86`). Ambience players use the weather bus and music players use the score bus (`:103-137`). Focused reading/dialogue screens lower weather to `-9 dB` and score to `-5.5 dB` over 0.38s when entering and 0.88s when leaving (`:88-101`). `main.gd` enables this focus only for `shop`, `dialogue`, `choice`, `ledger`, `skills`, `legacy`, `cinematic`, and `ending` (`src/core/main.gd:365`).

Everything else is effectively on Master:

- the six local `AudioStreamPlayer` effects are not assigned to an effects bus (`src/systems/atmosphere.gd:119-123`);
- the three `AudioStreamPlayer3D` positional voices are not assigned to a positional bus (`:123-129`);
- there is no UI bus and no user volume mixer. The pause action only toggles Master mute (`src/core/main.gd:515-517`).

This is simple and robust, but it prevents independent user control of music/weather/effects/UI and makes combat ducking entirely manual.

### 3.2 Loading and boot cost

Clips are lazily loaded through `_clip()` and cached (`src/systems/atmosphere.gd:32-54`). Essential cues are loaded eagerly, plus rain beds and the village score (`:131-137`). During progressive boot, `main.gd` appends 32 boot units that each warm one clip in a frame (`src/core/main.gd:208-210`). In headless mode all clips load synchronously and mixing is disabled (`src/systems/atmosphere.gd:135-140`). This is a good browser-game pattern: it moves decode cost off the title critical path without changing shipped package size.

### 3.3 Voice pools and stealing

Local effects use six non-positional voices. Keys in `ESSENTIAL` — boss ring/rush/breath, cassette, switch, pulse — may scan voices 0-5 and, if all are busy, stop and steal voice 0. Non-essential cues scan only voices 2-5 and are silently dropped if those four are busy (`src/systems/atmosphere.gd:17`, `:245-262`). Gain is clamped to `-45..-6 dB` and pitch to `0.7..1.45` (`:258-261`).

Consequences:

- footsteps are non-essential, so they cannot steal voice 0/1, but they continuously occupy the shared non-essential pool;
- `threat_scrape`, `signal_cast`, `signal_hit`, `clue`, `reveal`, `open`, `end`, `deny`, `gear_select`, and `cell_seated` are not essential even though several are important feedback events;
- stealing is not age- or priority-aware: a new essential cue always cuts voice 0, even if voice 0 currently carries a more important essential cue.

Directional audio uses three 3D voices with `unit_size=5`, `max_distance=29`, and a 4800 Hz attenuation filter (`src/systems/atmosphere.gd:123-129`). A 160 ms per-key debounce suppresses machine-gun repetition (`:264-270`). If all three directional voices are busy the cue is dropped; there is no priority, no 2D fallback for safety-critical telegraphs, and no occlusion model.

### 3.4 Beds, zones, and crossfades

`bed()` swaps two ambience players and performs an 0.82s equal-power fade (`src/systems/atmosphere.gd:142-166`). Only one scene bed is audible at the end of the crossfade. `main.gd` chooses `rain_eave` indoors/under hard-coded shelters, `canal` near the canal centerlines, otherwise `rain`, and re-evaluates every 0.13s (`src/core/main.gd:2257-2263`, `:2312`).

This zone-switched design is a strong first pass, but it is not a layered ambience model:

- canal water replaces rain instead of sitting underneath it;
- frogs are baked into `canal.ogg` at fixed gain (`tools/render_aaa_audio.py:275-277`);
- eave shelter is a separate loop, not dynamic filtering/occlusion of outdoor rain;
- the bed does not react to weather phase even though visual rain amount is animated (`src/systems/weather.gd:171`, `:186`);
- there are no random thunder, wind-gust, drip, roof-runoff, insect, or distant-water one-shot layers.

### 3.5 Score switching

`TRACK_FOR` maps play→monsoon, explore→explore, combat→tension, boss→boss, ending→ending (`src/systems/atmosphere.gd:15`). Target gains differ by mood (`:16`). Score crossfades are 1.55s equal-power swaps through two music players; ending is the only non-looping cue (`:182-228`). `quiet` fades music out rather than substituting a tape-specific piece (`:187-195`).

Peaceful music alternates mechanically every 85 seconds, with restored-site count flipping the parity (`src/systems/atmosphere.gd:171-173`). Combat music is a boolean: any live enemy in the nearest region, the overload loop, or a nearby co-op replica selects `combat`; only final wave 3 selects `boss` (`src/core/main.gd:2312-2314`). There is no intensity gradient for enemy distance, enemy count, player health, telegraph state, or boss phase.

### 3.6 Captions

Every bed, local cue, footstep, and directional cue emits `heard`; `main.gd` connects this directly to captions (`src/core/main.gd:149`). Captions are bilingual and weighted: weather/steps/dash weight 1, threat/narrative cues weight 3, boss cues weight 4, with per-key debounce (`src/systems/captions.gd:87-103`). This is a real accessibility strength.

Limitations: `main.gd` hides the whole captions layer outside the play screen (`src/core/main.gd:371`), so cinematic tape/switch cues are not captioned even when audible; `signal_hit` is not essential in the audio voice pool; and stale legacy keys remain in the caption dictionary.

### 3.7 Measured level structure

Asset loudness was measured with ffmpeg `loudnorm` and decoded-PCM analysis as a relative sanity check, not as a mastering verdict:

| asset | integrated loudness | true peak | typical playback gain | implication |
|---|---:|---:|---:|---|
| `field/rain.ogg` | -24.6 LUFS | -4.7 dBTP | -22 dB bed level | roughly -46.6 LUFS after gain, about 11 LU under the village score |
| `field/rain_eave.ogg` | -18.5 LUFS | -5.1 dBTP | -21.5 dB bed level | roughly -40.0 LUFS after gain; sheltered rain is closer to the score |
| `field/canal.ogg` | -24.5 LUFS | -4.9 dBTP | -20 dB bed level | roughly -44.5 LUFS after gain; quiet for the main water identity |
| `music-monsoon.mp3` | -25.1 LUFS | -4.4 dBTP | -10.5 dB | roughly -35.6 LUFS after gain; dominant continuous peaceful layer |
| `scorepack/explore.ogg` | -26.9 LUFS | -8.5 dBTP | -12 dB | roughly -38.9 LUFS after gain |
| `scorepack/tension.ogg` | -25.4 LUFS | -4.1 dBTP | -15.5 dB | roughly -40.9 LUFS after gain; combat music is intentionally recessed |
| `scorepack/boss.ogg` | -23.1 LUFS | -10.0 dBTP | -13 dB | roughly -36.1 LUFS after gain, but with large true-peak headroom |
| `field/pulse.ogg` | -13.2 LUFS | -3.5 dBTP | usually -6 dB | roughly -19.2 LUFS after gain; a short transient far above beds/music |
| `field/shadow.ogg` | -23.6 LUFS | -4.7 dBTP | -9 dB as damage, -20 dB as hit feedback | roughly -32.6 LUFS as damage and only -43.6 LUFS as hit feedback |
| `kit/gear_select.wav` | -21.9 LUFS | -4.1 dBTP | -9 dB | roughly -30.9 LUFS after gain; clear mechanical confirmation |
| `encounter/threat_scrape.wav` | -22.5 LUFS | -1.0 dBTP | -21 dB in its only use | roughly -43.5 LUFS after gain; likely subliminal for a threat reveal |

The gains are defensible as a quiet-night aesthetic, but they are not the product of an explicit loudness target or user calibration. `listening_mix.gd` verifies audibility/peak behavior in the real mixer; it does not enforce a target loudness hierarchy.

---

## 4. Event coverage matrix

| event family | current audio | assessment |
|---|---|---|
| walking | 3 variants each for stone/wood/mud; no immediate repeat; pitch 0.95-1.045 (`src/systems/atmosphere.gd:236-240`) | good base, but surface model is too coarse |
| sprint/dash | dash whoosh at -12 dB (`src/core/main.gd:151`) | present |
| jump/landing | none; landing only changes camera shock (`src/core/player.gd:247-258`) and jumping only sets vertical velocity/lens lift (`:82-85`) | missing |
| wading/canal water | canal proximity selects the water bed, while `_step_surface()` maps the same proximity unconditionally to `wood` (`src/core/main.gd:2265-2272`) | missing/wrong: shallow water is traversable (`src/core/world.gd:280-292`) |
| pulse cast | normal `pulse`; overload `signal_cast`; per-tool pitch 0.80/1.0/1.23 (`src/core/main.gd:1824-1828`) | present, but normal cast is same key with pitch only |
| pulse hit, normal combat | long `shadow` cue at -20 dB if any target hit (`src/core/main.gd:1853-1855`) | weak/incorrect duration and semantics |
| pulse hit, overload | purpose-built positional `signal_hit` (`src/systems/field_ambush.gd:131-132`) | good, but confined to optional loop |
| pulse whiff/no energy/cooldown | mostly silent returns (`src/core/main.gd:1813-1822`) | missing negative/soft feedback |
| ordinary enemy telegraphs | visual mesh only; `_begin_warn()` emits audio only when `kind==3` boss (`src/core/echo.gd:388-429`) | major combat readability gap |
| boss telegraphs | positional `boss_ring`/`boss_rush` at -8 dB (`src/core/main.gd:1762-1764`) | good foundation |
| boss phase opening | positional `boss_breath` (`src/core/main.gd:1762-1764`) | good |
| enemy strike impact | `strike` leads to player damage cue `shadow` at -9 dB (`src/core/echo.gd:464-468`; `src/core/main.gd:1792-1805`) | no attack whoosh/impact distinction or direction |
| player death | same damage cue, then death screen; no death sting | missing |
| enemy defeat | `clue` at -14 dB (`src/core/main.gd:1778-1790`) | semantically wrong; sounds like loot/evidence rather than defeat |
| sentinel counter/lock | positional cassette/switch (`src/core/echo.gd:131-137`, `:208-210`) | creative but mechanically cryptic |
| camp rest | receiver `open` (`src/core/main.gd:1384-1388`) | semantic mismatch |
| doors/lamps | same receiver `open` (`src/world/district_interiors.gd:446-451`) | missing door/lamp-specific foley despite latch sources |
| evidence/clues | `clue` | present but overused |
| shop purchase | `clue` (`src/core/main.gd:2066-2068`); insufficient funds/items silently return (`:2053-2060`) | partial; missing error |
| gear equip | `gear_select` only after selection (`src/core/main.gd:2028-2031`) | present; wheel open/move/holster are silent |
| cell refit | only completion `cell_seated`; start/progress silent (`src/core/main.gd:2293-2296`) | partial |
| salvage minigame | `switch` or `deny` per step (`src/core/main.gd:1522`) | basic but present |
| altar/station progress | `switch`, completion `open`/`reveal` (`src/core/main.gd:1557-1567`, `:1948-1960`) | present but generic |
| generic UI navigation | no hover/move/confirm/back/open/close sound set | major gap |
| map/pause/help/gear screens | no screen-specific paper/map/plastic/kit handling sound; they are also excluded from listening-focus ducking (`src/core/main.gd:365`) | missing/inconsistent |
| cinematics | tape-specific cassette/switch beats (`src/story/cinematic.gd:225-228`, `:244-264`, `:327-342`) | strongest narrative audio, but no captions outside play |
| co-op remote players | guest-triggered host-side fire replication plays the avatar gesture and visual ring but no audio (`src/systems/coop_game.gd:449-488`); remote footsteps are absent | missing |
| weather progression | fixed zone loops only | underdeveloped relative to visual storm/dawn simulation |

---

## 5. Quality assessment

### 5.1 Production-quality elements

- **Weather beds:** the rain/eave/canal loops are layered from recorded rain, drips, roof, canal, and frog-night material, filtered and crossfade-looped (`tools/render_aaa_audio.py:263-277`). Durations are long enough to avoid obvious machine-gun repetition: 33s, 24s, and 39s.
- **Footsteps:** real recorded gravel/wood/mud transients are extracted with spacing and per-surface EQ (`:280-289`). Runtime round-robin avoids immediate repeats and pitch-varies each step (`src/systems/atmosphere.gd:236-240`).
- **Kit/encounter foley:** shipping WAVs are layered mechanical/electrical recordings rather than the historical Bfxr/SciPy synth pass (`docs/FIELD_AUDIO.md:25`; `tools/render_aaa_audio.py:331-346`).
- **Score:** all five music cues are recorded Kevin MacLeod performances with documented CC-BY 4.0 provenance and required attribution (`docs/SCORE_TRACKS.md:3-13`). Loop lengths are musically sensible (96-126 seconds).
- **Accessibility:** directional boss captions are actionable ("move to the center", "clear the lane") rather than merely descriptive (`src/systems/captions.gd:10-12`).

### 5.2 Semi-production elements

- **One-shot foley quality is good, but semantic use is not.** `open` is a convincing receiver/latch composite (`tools/render_aaa_audio.py:318`), yet it is used for lamps, doors, rest, and wave start. `clue` is a UI-select composite (`:316`) used for enemy death. `shadow` is a 4.8s suspense/thunder/radio composite (`:322-323`) used as both injury and a quiet hit confirmation.
- **Music is high-quality but not very adaptive.** Broad 1.55s crossfades are clean, yet combat intensity is binary and peaceful alternation is time/parity based rather than scene-aware.
- **Positional audio is useful but sparse.** Bosses and a few sentinel/ambush events use it; ordinary enemies, remote players, water sources, doors, and interactive props do not.

### 5.3 Placeholder-like or legacy leftovers

- The root MP3 set is legacy compatibility output, not current production runtime content. `docs/FIELD_AUDIO.md` already describes root MP3s as compatibility exports; the renderer still regenerates them (`tools/render_aaa_audio.py:369-381`).
- `score.mp3` is explicitly a short magic/click composite, not a music score (`tools/render_aaa_audio.py:379-381`), and no runtime key consumes it.
- `frog.mp3` is an 18s standalone frog loop even though current canal frogs are baked into `canal.ogg` and `bed("frog")` aliases to `canal`.
- The Bfxr script `tools/render_kit_foley.cjs`, SciPy edit `tools/render_encounter_foley.py`, and first-pass `tools/edit_field_recordings.py` are historical. They are not part of the shipping asset pipeline described in `docs/FIELD_AUDIO.md`/`docs/ENCOUNTER_AUDIO.md`.

### 5.4 Loop seam defect

The renderer’s loop construction is almost right: it crossfades the loop head with material after the nominal end using equal-power weights (`tools/render_aaa_audio.py:209-217`). But line 218 then calls `fade(out, 0.025, 0.06)`, tapering the loop start and end. At runtime Godot loops the stream (`src/systems/atmosphere.gd:153`, `:214`), so each loop boundary goes through a deliberate low-energy notch. This affects all looped rain beds and all looped score cues. It will not click; it will periodically breathe or drop out, especially in sparse music.

The fix is small: for seamless loops, do not apply whole-file fade-in/out after the crossfade. Keep intentional fades only for true one-shots and the non-looping ending.

### 5.5 Provenance and reproducibility

The current pipeline is well documented: CC0 effect samples through the no-key Lots of Sounds API and CC-BY music copies, followed by offline PCM processing (`docs/FIELD_AUDIO.md:3-7`; `docs/SCORE_TRACKS.md:3-13`). No runtime network access or generation provider is involved.

Two caveats matter for future work:

1. **Render-time network is still required for sample metadata.** Even when a cached MP3 exists, `download_materials()` first calls the Lots of Sounds stream-metadata endpoint for every sample (`tools/render_aaa_audio.py:88-95`); `fetch()` can reuse a cached file only after a stream URL has been resolved (`:74-85`). It is therefore accurate to say "offline processing, no API keys" but not yet "fully offline reproducible from cache."
2. **Loudness control is rudimentary.** The renderer uses peak/RMS matching but not LUFS or true-peak limiting; there is no automated seam-energy or spectral-continuity regression.

---

## 6. Prioritized findings

Severity combines player impact, implementation risk, and evidence confidence.

| ID | severity | finding | evidence |
|---|---|---|---|
| F1 | high | Normal combat lacks clear hit, whiff, enemy-attack, and non-boss telegraph audio. | visual-only `_begin_warn()` except boss, `src/core/echo.gd:388-429`; hit fallback `src/core/main.gd:1853-1855` |
| F2 | high | Cue semantics are overloaded, preventing an learnable audio grammar. | `open`/`clue`/`shadow` uses in `src/core/main.gd:1387`, `:1566`, `:1735`, `:1789`, `:1800`, `:1854`, `:2067` |
| F3 | high | UI navigation and negative feedback are mostly silent. | silent buy failures `src/core/main.gd:2053-2060`; only success `clue` at `:2066-2068`; no generic UI registry/calls |
| F4 | high | 14 legacy root MP3s are unreachable and cost 1.645 MiB. | registry `src/systems/atmosphere.gd:22-30`; duplicate renderer `tools/render_aaa_audio.py:369-381` |
| F5 | medium-high | All seamless loops carry a boundary fade/dropout. | `tools/render_aaa_audio.py:209-218`; runtime looping `src/systems/atmosphere.gd:153`, `:214` |
| F6 | medium-high | Rain/water audio is static zone switching while visuals simulate changing rain and shallow water. | visual amount `src/systems/weather.gd:171`, `:186`; shallow canals `src/core/world.gd:280-292` |
| F7 | medium | Footstep surfaces do not match world materials or traversable water. | world asphalt/teak/river/turf materials `src/core/world.gd:273-300`, `:348-376`; only stone/wood/mud step sets |
| F8 | medium | Mixing lacks effects/UI/positional buses and user volume controls; voice stealing is blunt. | bus routing `src/systems/atmosphere.gd:103-129`; stealing `:245-262`; Master mute only `src/core/main.gd:515-517` |
| F9 | medium | Remote co-op players are visually present but sonically absent. | host-side remote fire replication `src/systems/coop_game.gd:449-488` creates gesture/ring but no cue; no remote footstep path |
| F10 | medium | Narrative cassette metadata is dead; cassette cues are less specific than designed. | metadata `src/story/narrative_text.gd:31-71`, hardcoded use `src/core/main.gd:1621-1625` |
| F11 | low-medium | Directional pool can silently drop safety cues and has no occlusion/fallback. | three voices and debounce `src/systems/atmosphere.gd:123-129`, `:264-278` |
| F12 | low | Documentation/comments are partially stale. | Bfxr comment `src/systems/atmosphere.gd:3` vs `docs/FIELD_AUDIO.md:25`; stale caption keys `src/systems/captions.gd:13-14` |
| F13 | low | Renderer is not fully offline-reproducible even with cached materials. | metadata request before cache use `tools/render_aaa_audio.py:88-95` |

---

## 7. Improvement plan in small verified units

The existing offline renderer can produce almost all missing concrete foley without new services. Its sample catalog already includes UI select/error, door and school latches, thunder, canal water, scrape, whoosh/deep whoosh, cinematic whoosh, impact, metal thud, radio static, magic reveal, camera/cassette/switch clicks, and multiple footstep sources (`tools/render_aaa_audio.py:39-56`, `:292-328`). It can crop, EQ, pitch, detect transients, layer, loop, RMS/peak-match, and encode WAV/Ogg/MP3. The main constraint is source licensing/provenance discipline, not tooling.

### Unit 1 — Baseline measurement and hygiene (0.5-1 day)

- Add a small audit script or test utility that reports asset duration, true peak, integrated loudness, loop-edge RMS, referenced/orphan status, and total payload.
- Update the stale Bfxr comment in `atmosphere.gd` and remove stale `frog`/`step-gravel0` caption rows only after confirming no compatibility requirement.
- Decide whether legacy MP3 compatibility is still externally required. If not, stop rendering/shipping the 12 duplicates plus `frog.mp3`/`score.mp3`, or exclude them from the web pck while keeping a regeneration option.
- Verify with `tests/field_audio.gd` and package-size before/after.

**Expected win:** 1.645 MiB smaller media payload and a permanent measurement baseline.

### Unit 2 — Fix loop-boundary fades (small, isolated)

- In `tools/render_aaa_audio.py`, split `looped()` into seamless-loop behavior and intentional fade behavior; remove the final 25/60 ms whole-file fade for loops.
- Re-render only `rain`, `rain_eave`, `canal`, `music-monsoon`, `explore`, `tension`, and `boss`. Do not change the ending fade.
- Add automated checks: first/last 100 ms RMS must be within a target tolerance of body RMS; run `tests/score_rules.gd` and `tests/field_audio.gd`.

**Expected win:** less audible periodic breathing/dropout with no runtime code risk.

### Unit 3 — Introduce explicit buses and user controls (small runtime unit)

- Add `MonsoonSFX`, `MonsoonPositional`, and `MonsoonUI` buses; route existing effect and spatial players without changing cue assets.
- Add separate volume sliders or at least music/weather/effects toggles in pause/settings. Keep Master mute as a global shortcut.
- Extend `tests/listening_mix.gd` to assert bus assignment and non-zero captured output.

**Expected win:** controllable mix and a foundation for combat/weather ducking.

### Unit 4 — Minimum combat readability pass (highest gameplay value)

Render and wire a small set before attempting a large combat redesign:

- `hit_confirm` short transient for normal pulse hits; keep positional overload `signal_hit` as a special layer.
- `player_hurt` short impact/distortion distinct from `shadow`.
- `enemy_defeat` dissolve/receiver-dropout cue distinct from `clue`.
- 2-3 ordinary telegraph cues by shape family (lane, circle/fan, heavy sentinel), positional and captioned.
- optional attack whoosh/impact split for close strikes.

Wire enemy hit feedback where `enemy.hit()` is known (`src/core/main.gd:1848-1855`), player damage in `_damage()` (`:1796-1805`), defeat in `_defeated()` (`:1778-1790`), and telegraphs in `_begin_warn()` (`src/core/echo.gd:388-429`). Verify with `tests/encounter_audio.gd` plus a new non-boss telegraph capture test.

### Unit 5 — Core UI sound language

Use existing `ui_select`, `ui_error`, camera/cassette/switch source material to render short variants:

- `ui_hover` / `ui_move` (very quiet, 40-90 ms)
- `ui_confirm` and `ui_back`
- `ui_error` distinct from diegetic salvage `deny`
- `ui_open` / `ui_close` or screen-specific paper/map/kit handling sounds

Wire centrally where HUD actions are emitted, then suppress duplicates in flows that already play diegetic cues. Keep UI captions optional/weighted low because the UI is visible. Add listening-mix checks for bounded peaks and no overlapping flood when navigating quickly.

### Unit 6 — Interaction-specific foley

- Render door open/close and lamp on/off from existing latch/switch sources; stop using receiver `open` for every physical object.
- Add jump and landing variants by surface; hook the existing ground/landing detection in `player.gd`.
- Add refit-start and refit-loop or a short charging sequence before `cell_seated`.
- Honor `narrative_text.gd` cue metadata in `_read_narrative()` rather than hardcoding `clue` for all non-`ack` clues.
- Verify with `tests/field_audio.gd` and focused runtime tests around interiors/player movement.

### Unit 7 — Surface-aware movement audio

- Add at least `step_water`/`wade` and preferably concrete/asphalt and metal variants. The existing renderer already extracts real transients; additional CC0 sources can be added through the same provenance table.
- Correct surface detection so shallow canal water is water even when a wooden crossing is nearby, while actual teak crossings remain wood.
- Map asphalt roads separately from stone/gravel if the difference is audible; otherwise intentionally document the simplification.
- Extend the existing zone assertions in `tests/field_audio.gd` to canal/wading positions.

### Unit 8 — Layered dynamic ambience

Move from one active bed to independent layers:

1. continuous rain base whose gain follows weather phase;
2. eave/interior occlusion layer or filtered send;
3. positional or distance-blended canal water;
4. sparse random drip/runoff/insect/frog one-shots;
5. rare distant thunder/gust one-shots, weighted carefully for reduced intensity near dawn.

This can begin with two or three players rather than a full procedural system. The critical change is that canal and shelter no longer replace all rain. Verify captured peaks and bed transitions in `tests/listening_mix.gd`; preserve the existing focus duck behavior.

### Unit 9 — Co-op and positional polish

- Replicate remote player pulse cast/hit and footsteps as positional cues at controlled gain.
- Add a directional voice-priority/fallback rule: safety-critical telegraphs should steal the oldest non-boss positional voice or fall back to quiet 2D rather than disappearing.
- Optionally add simple occlusion/low-pass behavior when interiors or walls block line of sight.
- Verify with `tests/encounter_audio.gd` and multiplayer manual QA.

### Unit 10 — Adaptive score refinement (after SFX coverage)

- Replace boolean combat music with intensity states: no threat → explore/play; distant/enemy spawned → low tension; engaged/telegraphing → full tension; boss phase → boss.
- Consider filtered/alternate edits of the licensed cues rather than pretending stems exist. Do not claim interactive stems unless multitracks are actually available.
- Use `tests/score_rules.gd` as the regression harness and extend it for new state transitions.

### Unit 11 — Renderer reproducibility and loudness targets

- Cache the Lots of Sounds stream metadata or record immutable source URLs/hashes so cached renders can run without network metadata resolution.
- Add ffmpeg loudnorm/true-peak measurement to the render report and choose explicit playback loudness targets for beds, UI, footsteps, combat feedback, and score.
- Keep the no-key/public-source approach. Do not add runtime downloads.

---

## 8. Suggested first implementation order

If only the first few items are funded/scheduled, do them in this order:

1. **Unit 4 combat readability** — largest moment-to-moment player benefit.
2. **Unit 2 loop seam fix** — small, low-risk, affects every minute of play.
3. **Unit 5 UI sound language** — makes the game feel finished across menus.
4. **Unit 3 buses/controls** — enables safe mixing growth.
5. **Unit 1 legacy/payload hygiene** — easy packaging win once compatibility is confirmed.
6. **Unit 8 ambience layering** — largest atmospheric upgrade, but should follow measurement/control groundwork.
7. **Units 6-7 interaction and surface detail** — strong polish after the core grammar exists.

This order front-loads player-perceivable coverage while keeping each unit small enough to verify with the existing headless mixer tests.

---

## 9. Verification commands already present in the repository

From `docs/FIELD_AUDIO.md:37-42` and `docs/ENCOUNTER_AUDIO.md:19-22`:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/listening_mix.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/encounter_audio.gd
```

Also relevant:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/field_audio.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/score_rules.gd
```

`tests/field_audio.gd` already verifies clip existence/type, distinct beds, rain-zone selection, step-surface selection, and pool sizes. `tests/score_rules.gd` verifies mood-to-track mapping and score lengths. `tests/listening_mix.gd` and `tests/encounter_audio.gd` use the real Godot software mixer and capture buffers rather than merely checking file existence. New sound units should extend these tests instead of relying only on manual listening.
