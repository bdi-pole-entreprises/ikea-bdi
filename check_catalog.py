"""Checks deploy/catalog.json before it is published. Usage: python check_catalog.py"""
import json
import sys
from pathlib import Path

SITE = Path(__file__).parent / "deploy"
ICONS = {"textile", "lamp", "box", "rug", "kitchen", "ecocup"}  # the ICONS object of index.html


def bilingual(value):
    return isinstance(value, dict) and all(isinstance(value.get(k), str) for k in ("fr", "en"))


def check(c):
    errors = []
    cats = {x["id"] for x in c["categories"]}
    ids = [p["id"] for p in c["products"]]
    errors += [f"{i}: id used more than once" for i in sorted({i for i in ids if ids.count(i) > 1})]
    for p in c["products"]:
        notice = p.get("notice")
        if p.get("cat") not in cats:
            errors.append(f"{p['id']}: unknown category {p.get('cat')!r}")
        if p.get("icon") not in ICONS:
            errors.append(f"{p['id']}: unknown icon {p.get('icon')!r}")
        for field in ("title", "body") if notice else ("name", "size"):
            if not bilingual(p.get(field)):
                errors.append(f"{p['id']}: {field} needs a text in fr and in en (size may be empty: \"\")")
        if notice:
            continue
        if type(p.get("ikea_price")) not in (int, float) or p["ikea_price"] <= 0:
            errors.append(f"{p['id']}: ikea_price must be a number, with a point and no quotes")
        for field in ("sw", "url"):
            if not p.get(field):
                errors.append(f"{p['id']}: {field} is missing")
        if p.get("img") and not (SITE / p["img"]).is_file():
            errors.append(f"{p['id']}: the photo {p['img']} does not exist")
    sold = {p["id"] for p in c["products"] if not p.get("notice")}
    for kit in c["kits"]:
        errors += [f"{kit['id']}: {i} is not a product" for i in kit["items"] if i not in sold]
    if not c["version"]:
        errors.append("version is empty")
    return errors, len(sold)


if __name__ == "__main__":
    try:
        errors, n = check(json.loads((SITE / "catalog.json").read_text(encoding="utf-8")))
    except json.JSONDecodeError as e:
        sys.exit(f"catalog.json IS BROKEN at line {e.lineno}: {e.msg} (look at that line and the one above)")
    except KeyError as e:
        sys.exit(f"catalog.json IS BROKEN: the field {e} is missing")
    if errors:
        sys.exit("catalog.json HAS ERRORS:\n  " + "\n  ".join(errors))
    print(f"catalog.json OK: {n} products")
