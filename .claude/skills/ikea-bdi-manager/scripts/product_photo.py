"""Saves the photo of an IKEA product in deploy/images/, in the format of the others.

    python product_photo.py <IKEA product URL> <name.webp>

White background, longest side 640 px, WebP quality 82. Needs Pillow: python -m pip install pillow
Look at the photo afterwards: it must show the right product and the right colour.
"""
import io
import re
import sys
import urllib.request
from pathlib import Path

from PIL import Image

from ikea_check import SITE, UA, fetch, item_no

if len(sys.argv) != 3 or not re.fullmatch(r"[a-z0-9-]+\.webp", sys.argv[2]):
    sys.exit(__doc__)
url, name = sys.argv[1:]
target = Path(SITE) / "images" / name
if target.exists():
    sys.exit(f"{target.name} already exists. Choose another name, or move the old photo away first.")
final, html = fetch(url)
if not item_no(url) or item_no(url) not in final:
    sys.exit("IKEA does not open that product: the link is wrong or the product is gone.")
photo = re.search(r'<meta property="og:image"[^>]*content="([^"]+)"', html)
if not photo:
    sys.exit("The page has no og:image. Save the photo by hand.")
with urllib.request.urlopen(urllib.request.Request(photo[1], headers={"User-Agent": UA}), timeout=30) as r:
    img = Image.open(io.BytesIO(r.read())).convert("RGBA")
canvas = Image.new("RGB", img.size, "white")
canvas.paste(img, mask=img.getchannel("A"))
canvas.thumbnail((640, 640))
canvas.save(target, "WEBP", quality=82, method=6)
print(f"{target} {canvas.size[0]}x{canvas.size[1]}")
