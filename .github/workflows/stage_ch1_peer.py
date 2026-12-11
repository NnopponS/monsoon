"""Ship the browser room bridge beside the unmodified PCK, under the Pages subpath."""
from hashlib import sha256
from pathlib import Path
from shutil import copyfile
import sys

FILES = ("bridge.mjs", "authority.mjs", "vendor/peerjs.min.js", "vendor/LICENSE")

def stage(game, web):
    entry = web / "index.html"
    html = entry.read_text()
    anchor = '<script src="index.js"></script>'
    if html.count(anchor) != 1 or "online/peer/bridge.mjs" in html:
        raise ValueError("Unexpected or already-modified Godot web shell")
    for filename in FILES:
        rel = Path("online/peer") / filename
        src, target = game / rel, web / rel
        if not src.is_file() or not src.stat().st_size:
            raise ValueError("Missing room bridge asset: " + str(rel))
        if filename == "vendor/peerjs.min.js" and sha256(src.read_bytes()).hexdigest() != "7604d8c31bec4f134b0d15c2d80b1d095ea18af005354f439f14291fcd7b4168":
            raise ValueError("Unexpected PeerJS 1.5.5 bundle. Review the upstream package and license before updating the hash.")
        target.parent.mkdir(parents=True, exist_ok=True)
        copyfile(src, target)
    # Keep the project subpath intact. No remote dependency is fetched just to play solo.
    # Loading the initial signal service is deferred until the player starts online play.
    # The genuine PeerJS constructor lives in our vendored ES module dependency.
    startup = "(function () {"
    if html.count(startup) != 1:
        raise ValueError("Unexpected Godot startup wrapper")
    html = html.replace(anchor, '<script>window.monsoonPeerLoaded=import("./online/peer/bridge.mjs").catch(function(error){console.error("Room bridge failed to load:", error);});</script>\n' + anchor)
    html = html.replace(startup, "(async function () {\n\tawait window.monsoonPeerLoaded;")
    entry.write_text(html)

if __name__ == "__main__":
    stage(Path(sys.argv[1]), Path(sys.argv[2]))
