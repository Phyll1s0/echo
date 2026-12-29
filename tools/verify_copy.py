"""Check ECHO's bilingual catalogue and the published room index against game data."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STRING = r'"(?:[^"\\]|\\.)*"'
FORMAT = re.compile(r"%(?:0?\d+)?[sdfi]")


def verify():
    raw = (ROOT / "i18n/zh_CN.po").read_text()
    pairs = re.findall(r"^msgid (" + STRING + r")\nmsgstr (" + STRING + r")$", raw, re.M)
    assert len(pairs) == raw.count("\nmsgid "), "Malformed or multiline PO entry"
    translations = {}
    for key, value in pairs:
        en, zh = json.loads(key), json.loads(value)
        assert en not in translations and zh.strip(), en
        assert FORMAT.findall(en) == FORMAT.findall(zh), en
        translations[en] = zh
    version = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text())[1]
    assert "ECHO " + version + "\n" in translations.pop("")
    presets = (ROOT / "export_presets.cfg").read_text().replace('\\"', '"')
    for field in ['application/version', 'application/short_version']:
        assert f'{field}="{version}"' in presets, field
    assert f'name="application-version" content="{version}"' in presets, "Web version"
    scripts = "\n".join(p.read_text() for p in (ROOT / "scripts").glob("*.gd"))
    used = {json.loads(s) for s in re.findall(STRING, scripts)}
    required = {json.loads(s) for s in re.findall(r'\btr\((' + STRING + r')', scripts)}
    readme = (ROOT / "README.md").read_text()
    for name in ("levels", "extra"):
        rooms = json.loads((ROOT / ("data/" + name + ".json")).read_text())
        for number, room in enumerate(rooms, start=1):
            required.update([room["chapter"], room["title"]])
            # Display numbers can move. The public link must keep the stable ID.
            label = room["id"] if name == "extra" else f"{number:02d}"
            link = f'[{label} {room["title"]}](https://phyll1s0.com/echo/?room={room["id"]})'
            assert link in readme, ("Stale room index", link)
            for plan in [room] + ([room["alternate"]] if "alternate" in room else []):
                required.update([plan["intro"], *plan["hints"]])
                assert plan["hints"] and plan["recordings"] and plan["final"], room["id"]
                # The route sheet uses the actual inputs, never a second handwritten solution.
                assert not any(re.search(r"\b[UDLR]{5,}\b", line) for line in plan["hints"]), room["id"]
    assert not required - translations.keys(), ("Missing translations", required - translations.keys())
    stale = translations.keys() - used - required
    assert not stale, ("Unused translations", stale)
    for path in [ROOT / "README.md", *(ROOT / "docs").rglob("*.md")]:
        for target in re.findall(r"\]\(([^)]+)\)", path.read_text()):
            if not target.startswith(("https://", "http://", "#")):
                assert (path.parent / target.split("#", 1)[0]).is_file(), ("Broken link", path, target)
    print(f"ECHO copy: {len(translations)} bilingual entries, matching format arguments, version {version}")


if __name__ == "__main__":
    verify()
