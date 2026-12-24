# Chapter 1 web release

The source project at the repository root is the new game (the opening takes place in Ton’s rented room). Its Web build lives at `/monsoon/`. It does not link into the retired game.

## Online rooms

One browser hosts the game. Guests connect by code or invite link using PeerJS signaling and peer-to-peer WebRTC data channels. The host keeps the tab open. The JS bridge, PeerJS library, and MIT license ship with the site. No Cloudflare Worker, secret, repository relay URL, or user account is needed. Public signaling availability is an external dependency; restrictive networks may still prevent a connection. No paid TURN/SLA or persistent room service is assumed.

## Publish and check

Use GitHub Pages → **Build and deployment → GitHub Actions**. Before replacing the old source, archive **the verified current main commit** under an unused branch name. Make the new source commit a descendant of that precise commit. One safe Git CLI preflight/update is:

```sh
set -eu
test "$(git ls-remote origin refs/heads/main | cut -f1)" = "$OLD"
git merge-base --is-ancestor "$OLD" "$NEW"
test -z "$(git ls-remote origin "refs/heads/$BACKUP")"
git push --atomic --force-with-lease="refs/heads/main:$OLD" --force-with-lease="refs/heads/$BACKUP:" origin "$OLD:refs/heads/$BACKUP" "$NEW:refs/heads/main"
git ls-remote origin refs/heads/main "refs/heads/$BACKUP"
```

If protected, create and verify the archive first, then use a protected PR. Never bypass protection or blindly force-push. Local/editor caches, test outputs, third-party credentials and obsolete website exports do not belong in the source tree.

Each PR, `review/chapter1-peer-*` push and main push imports/parses the source, verifies the SHA256 of the official Godot editor and templates, and exports the single-threaded 4.7.2 compatibility build. The web packager places the local PeerJS bridge and dependency beside the PCK under the correct Pages subpath. The CI check clicks Solo and checks that P00 appears. It also launches separate Chromium hosts and guests, creates/joins a room, starts the game, and checks actual WebRTC transport. It uses a real loopback PeerServer so third-party service outages cannot block source testing. The separate advisory step uses the same vendored production bridge with its default public signaling configuration. See `public-signal.json` for registration, join, and start; failure is reported independently from the deterministic build. Captures and logs are in the Actions evidence artifact.

Only green builds on main deploy. On the public URL check `build-revision.txt` against the released commit. Then verify the room from two separate networks against the **public** signaling service (no test override); a localhost CI success is not that independent WAN check.

## Cross-device optimization & input (2026-12-24)

- **Export lean payload:** `export_presets.cfg` excludes `tests/*,docs/*,art/*,tools/*,*.md,*.zip,*.blend` and enables `vram_texture_compression/for_mobile=true`.
- **Lean VO audio:** All 2,364 clips (`1,182` TH + `1,182` EN) are mastered to `-16.0 LUFS` median and encoded at `32 kHz` mono Ogg Vorbis `-q:a 2` (`104.86 MB → 78.00 MB`, saving 26.86 MB / 25.6%).
- **PNG optimization:** `icon.png` (`2.29 MB → 36.6 KB`) and `assets/ui/world_map.png` (`1.74 MB → 167.8 KB`), plus 63 unreferenced third-party ghost textures purged (`13.6 MB`).
- **Quality tiers (Low / Standard / High):** Render scales `0.62 / 0.80 / 1.00`, rain/splash particle ratios, shadow toggle/distance (`off / 18m / 28m`), `visibility_range_end` (`62 / 95 / 150 m`), distance-culled lights, and underground rain/Ta Lang culling. Touch/mobile devices default to `Low` on first launch.
- **Xbox & PlayStation controllers:** Auto-detects DualSense/DualShock/PlayStation (`✕ ○ □ △ L1/R1 L2/R2`) vs Xbox (`A B X Y LB/RB LT/RT`) glyphs via Web Gamepad API, with full 14-action button & trigger remapping, automatic conflict swap, deadzone, invert Y, and haptics persisted in `user://khlong_tan_options.cfg`.
- **Mobile touch controls & editor:** `Auto / On / Off` touch HUD with virtual joystick, combat/tool/utility buttons, and a live in-game Button Layout Editor (drag to move, resize, opacity, optional hide/show, `Default` / `Lefty` / `Compact` presets) persisted across sessions.

