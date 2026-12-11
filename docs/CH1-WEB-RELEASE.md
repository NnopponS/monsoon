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
