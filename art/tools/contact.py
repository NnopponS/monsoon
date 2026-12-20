"""Exercise the unchanged game contact fixture against an isolated candidate pair."""
from pathlib import Path
import runpy
import shutil
import sys
import tempfile

art = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as sandbox:
    for family, folder, stem in (("tools", "models/weapons", "reel_recorder"),
                                 ("people", "ch1_player_hands", "recorder_grips")):
        target = Path(sandbox)/"assets"/folder
        target.mkdir(parents=True)
        folder = "alternatives" if family=="tools" and "refit" in sys.argv else "exports"
        shutil.copyfile(art/family/folder/(stem+".glb"), target/(stem+".glb"))
    sys.argv.append(sandbox)
    runpy.run_path(str(art.parent/"tests/ch1_recorder_surface_contact.py"), run_name="__main__")
