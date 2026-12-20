"""Read-only handoff check for SWE and Codex. Run from any working directory."""
from pathlib import Path
import re
import subprocess
import sys

sys.dont_write_bytecode = True
from check_models import ART, ROOT, FAMILIES, glb, stats


def inventory(art):
    report = art/"stage.md"
    rows = {}
    for line in report.read_text(encoding="utf8").splitlines():
        if not line.startswith("| "):
            continue
        family,stem,master,export,triangles,surfaces = map(str.strip,line.strip("|").split("|"))
        if family=="Family":
            continue
        key = family,stem
        if key in rows or min(int(master),int(export))<1:
            raise ValueError(f"Invalid inventory row {key}")
        rows[key] = int(triangles),int(surfaces)
    found = set()
    for pattern in ("*/masters/*.blend","*/exports/*.glb","*/alternatives/*.blend","*/alternatives/*.glb"):
        for path in art.glob(pattern):
            option = path.parent.name=="alternatives"
            family = path.parent.parent.name+(" option" if option else "")
            key = family,path.stem
            if key not in rows or path.stat().st_mtime_ns>report.stat().st_mtime_ns:
                raise ValueError(f"Reopen inventory after change to {path}")
            if path.suffix==".glb" and rows[key]!=stats(glb(path)):
                raise ValueError(f"Cost changed for {path}")
            found.add((key,path.suffix))
    for key in rows:
        for ext in (".glb",".blend"):
            if (key,ext) not in found:
                raise ValueError(f"Missing {key} {ext}")
    return rows


def check_text(art,rows):
    for name in ("PLAN","NEXT","REVIEW","TTD"):
        page = art/(name+".md")
        for link in re.findall(r"\]\(([^)]+)\)",page.read_text(encoding="utf8")):
            if not (art/link.split("#")[0]).is_file():
                raise ValueError(f"{name} missing local link {link}")
    text = (art/"NEXT.md").read_text(encoding="utf8")
    cursor, = re.findall(r"\*\*Cursor ([A-Z][0-9]+[a-z]?)\*\*",text)
    if text.count("| "+cursor+" |")!=1:
        raise ValueError(f"Expected one open step for {cursor}")
    n = sum(f in FAMILIES for f,_ in rows)
    variants = sum(f.endswith(" option") for f,_ in rows)
    extra = len(rows)-n-variants
    for phrase in (f"{n}/{n} source pairs",f"{extra} procedural",f"{variants} alternatives"):
        if phrase not in text:
            raise ValueError(f"Refresh NEXT.md counts including {phrase}")
    print(f"Verified {len(rows)} pairs and review links. Resume {cursor}.")


if __name__=="__main__":
    if not (ART/".gdignore").is_file():
        raise ValueError("Missing art/.gdignore")
    for script in ("check_models.py","places/ledger.py"):
        subprocess.run([sys.executable,"-B",str(ART/script)],cwd=ROOT,check=True)
    subprocess.run(["git","diff","--exit-code","HEAD","--","assets","src"],cwd=ROOT,check=True)
    additions = subprocess.check_output(["git","ls-files","--others","--exclude-standard","assets","src"],cwd=ROOT)
    if additions:
        raise ValueError("Review unexpected additions in assets or src")
    check_text(ART,inventory(ART))
