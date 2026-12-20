# Source model coverage

68/68 pairs present. 0 rows need review.

Run `python art/check_models.py --write` from the repository root. Counts are source / candidate per mesh definition, not rendered instances or draw calls. Checked means paired files and structural checks only. Verify skin deformation, sockets, material fidelity, performance and visual direction separately. Additional procedural models are outside this denominator.

| Source | Family | Triangles | Primitives | Contract check |
|---|---|---:|---:|---|
| assets/ch1_boatman/boat_hauler.glb | spirits | 15840 / 17460 | 3 / 4 | checked |
| assets/ch1_gate/forge_pull.glb | tools | 1796 / 2383 | 1 / 2 | checked |
| assets/ch1_gate/ton_latch_hand.glb | people | 13790 / 13790 | 1 / 1 | checked |
| assets/ch1_mali/mali_house.glb | places | 12456 / 14664 | 61 / 62 | checked |
| assets/ch1_p00/fon_cassette.glb | tools | 2174 / 2570 | 4 / 5 | checked |
| assets/ch1_p00/owner_mark.glb | tools | 302 / 410 | 2 / 3 | checked |
| assets/ch1_p00/room_set.glb | tools | 29576 / 30084 | 28 / 29 | checked |
| assets/ch1_p00/unlabelled_cassette.glb | tools | 2174 / 2570 | 4 / 5 | checked |
| assets/ch1_p00/wet_packet_closed.glb | tools | 320 / 320 | 2 / 2 | checked |
| assets/ch1_p00/wet_packet_open.glb | tools | 384 / 384 | 3 / 3 | checked |
| assets/ch1_p00/woven_cloth.glb | tools | 3476 / 4796 | 2 / 3 | checked |
| assets/ch1_player_hands/recorder_grips.glb | people | 23488 / 23488 | 4 / 4 | checked |
| assets/models/characters/mali.glb | people | 18090 / 21222 | 14 / 15 | checked |
| assets/models/characters/party_aom.glb | people | 18706 / 20158 | 13 / 14 | checked |
| assets/models/characters/party_ek.glb | people | 19628 / 21080 | 13 / 14 | checked |
| assets/models/characters/party_khim.glb | people | 19412 / 20864 | 13 / 14 | checked |
| assets/models/characters/player.glb | people | 15228 / 16680 | 13 / 14 | checked |
| assets/models/characters/villager_a.glb | people | 15246 / 17416 | 15 / 16 | checked |
| assets/models/characters/villager_b.glb | people | 15246 / 17416 | 15 / 16 | checked |
| assets/models/characters/villager_c.glb | people | 15246 / 17416 | 15 / 16 | checked |
| assets/models/districts/landing_booth.glb | places | 1118 / 2090 | 5 / 6 | checked |
| assets/models/districts/market_walk.glb | places | 33859 / 35975 | 11 / 12 | checked |
| assets/models/enemies/ghosts/belle.glb | spirits | 20184 / 21054 | 13 / 14 | checked |
| assets/models/enemies/ghosts/g01_phrai_nam.glb | spirits | 1388 / 3540 | 46 / 47 | checked |
| assets/models/enemies/ghosts/g02_preta.glb | spirits | 2468 / 6190 | 51 / 52 | checked |
| assets/models/enemies/ghosts/g03_drowned_stepsire.glb | spirits | 54946 / 56816 | 10 / 11 | checked |
| assets/models/enemies/ghosts/g04_shadow_many_hands.glb | spirits | 9885 / 10871 | 5 / 6 | checked |
| assets/models/flora/palm_v0.glb | market | 6996 / 6996 | 6 / 6 | checked |
| assets/models/flora/palm_v1.glb | market | 6068 / 6068 | 6 / 6 | checked |
| assets/models/flora/palm_v2.glb | market | 6208 / 6208 | 6 / 8 | checked |
| assets/models/flora/tree_v0.glb | market | 1744 / 2288 | 88 / 88 | checked |
| assets/models/flora/tree_v1.glb | market | 1352 / 1768 | 68 / 68 | checked |
| assets/models/flora/tree_v2.glb | market | 2000 / 2624 | 101 / 101 | checked |
| assets/models/props/bananas.glb | market | 680 / 680 | 34 / 34 | checked |
| assets/models/props/basket.glb | market | 1228 / 460 | 15 / 15 | checked |
| assets/models/props/battery.glb | tools | 248 / 556 | 6 / 8 | checked |
| assets/models/props/boat_hull.glb | market | 5396 / 5636 | 13 / 14 | checked |
| assets/models/props/candle.glb | market | 260 / 510 | 8 / 8 | checked |
| assets/models/props/cassette.glb | tools | 1164 / 1794 | 17 / 19 | checked |
| assets/models/props/cc0_bamboo.glb | market | 644 / 644 | 1 / 1 | checked |
| assets/models/props/cc0_bambooleaf.glb | market | 82 / 82 | 1 / 1 | checked |
| assets/models/props/cc0_barrel.glb | market | 1312 / 1312 | 1 / 1 | checked |
| assets/models/props/cc0_cart.glb | market | 2659 / 2659 | 1 / 1 | checked |
| assets/models/props/cc0_crate.glb | market | 784 / 784 | 1 / 1 | checked |
| assets/models/props/chilis.glb | market | 152 / 152 | 3 / 3 | checked |
| assets/models/props/club.glb | tools | 1432 / 2032 | 2 / 4 | checked |
| assets/models/props/driedfish.glb | market | 380 / 380 | 3 / 3 | checked |
| assets/models/props/flaregun.glb | tools | 944 / 1772 | 4 / 6 | checked |
| assets/models/props/flowers.glb | market | 852 / 852 | 43 / 43 | checked |
| assets/models/props/goods_bag.glb | market | 272 / 368 | 14 / 14 | checked |
| assets/models/props/herbs.glb | market | 572 / 572 | 3 / 3 | checked |
| assets/models/props/house_v0.glb | places | 2656 / 4452 | 7 / 8 | checked |
| assets/models/props/house_v1.glb | places | 2668 / 4864 | 7 / 8 | checked |
| assets/models/props/house_v2.glb | places | 2620 / 4452 | 7 / 8 | checked |
| assets/models/props/house_v3.glb | places | 2668 / 4708 | 7 / 8 | checked |
| assets/models/props/incense.glb | market | 316 / 316 | 3 / 4 | checked |
| assets/models/props/kite.glb | market | 920 / 818 | 18 / 21 | checked |
| assets/models/props/knife.glb | tools | 420 / 724 | 3 / 4 | checked |
| assets/models/props/loudspeaker_tower.glb | places | 560 / 2156 | 3 / 4 | checked |
| assets/models/props/oilcan.glb | tools | 308 / 572 | 10 / 12 | checked |
| assets/models/props/pump_house.glb | places | 336 / 2204 | 7 / 8 | checked |
| assets/models/props/school.glb | places | 1692 / 4096 | 17 / 18 | checked |
| assets/models/props/spirit_house.glb | places | 692 / 1784 | 11 / 12 | checked |
| assets/models/props/stilt_house.glb | places | 2656 / 4524 | 7 / 8 | checked |
| assets/models/props/temple.glb | places | 724 / 3796 | 10 / 11 | checked |
| assets/models/props/trap.glb | market | 472 / 546 | 2 / 3 | checked |
| assets/models/weapons/fp_hands.glb | people | 7760 / 8208 | 48 / 50 | checked |
| assets/models/weapons/reel_recorder.glb | tools | 4448 / 6110 | 53 / 62 | checked |
