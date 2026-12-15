"""Rebuild the bundled UI fonts. Install fonttools, then run from project root."""
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
import urllib.request

cache = Path("checks/windows/fonts")
cache.mkdir(parents=True, exist_ok=True)
out = Path("game/fonts")
out.mkdir(exist_ok=True)
game = Path("game")
alphabet = set(range(32,127))
for path in [game/"project.godot", *game.rglob("*.gd")]:
    alphabet.update(ord(c) for c in path.read_text() if ord(c) > 127)
for family, weight in [("Sans","Medium"), ("Serif","Regular")]:
    url = f"https://raw.githubusercontent.com/notofonts/noto-cjk/main/{family}"
    for ext, remote in [("otf",f"SubsetOTF/SC/Noto{family}SC-{weight}.otf"), ("txt","LICENSE")]:
        dst = cache/f"{family}.{ext}"
        if not dst.exists():
            urllib.request.urlretrieve(f"{url}/{remote}",dst)
    font = TTFont(cache/f"{family}.otf")
    copyright = font["name"].getDebugName(0)
    (out/f"{family}-OFL.txt").write_text(f"{copyright}\nSource: {url}/SubsetOTF/SC/Noto{family}SC-{weight}.otf\nSubset for the game UI.\n\n"+(cache/f"{family}.txt").read_text())
    sub = subset.Subsetter()
    sub.populate(unicodes=alphabet)
    sub.subset(font)
    name = "Borrowed "+family
    for entry in font["name"].names:
        if entry.nameID in (1,3,4,6,16):
            entry.string = (name.replace(" ","") if entry.nameID == 6 else name).encode(entry.getEncoding())
    font["CFF "].cff.fontNames[0] = name.replace(" ","")
    top = font["CFF "].cff.topDictIndex[0]
    top.FamilyName = top.FullName = name
    dst = out/f"ui-{family.lower()}.otf"
    font.save(dst)
    missing = alphabet - TTFont(dst).getBestCmap().keys()
    print(dst, "missing:", "".join(map(chr, sorted(missing))))
    assert not any(0x4e00 <= cp <= 0x9fff for cp in missing)
