"""Checks the catalogue against ikea.fr: price, stock per store, delivery. It changes nothing.

    python ikea_check.py                    every product of deploy/catalog.json
    python ikea_check.py mug-fargklar ...   only these ids
    python ikea_check.py https://www.ikea.com/fr/fr/p/...   a product that is not in the catalogue yet
    python ikea_check.py --stores 285,432   other stores (IKEA store codes)
    python ikea_check.py --demo             self-check, touches nothing

Exit code 1 when a price moved, a page is gone or a product has no way to be bought.
"""
import json
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
SITE = Path(__file__).resolve().parents[4] / "deploy"
STORES = {"285": "Velizy", "432": "Thiais", "082": "Evry"}
API = "https://api.ingka.ikea.com/cia/availabilities/ru/fr?itemNos={}&expand=StoresList"
# The public client id that ikea.fr itself sends. If IKEA changes it, copy the new one from the
# network tab of a product page (request to api.ingka.ikea.com).
API_HEADERS = {"Accept": "application/json;version=2", "X-Client-Id": "b6c117e5-ae61-4ef5-b4cc-e0b1e37f0631"}
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/126.0 Safari/537.36"


def fetch(url, headers=None):
    req = urllib.request.Request(url, headers={"User-Agent": UA, **(headers or {})})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.geturl(), r.read().decode("utf-8", "replace")


def item_no(url):
    m = re.search(r"-s?(\d{8})/?$", url)
    return m.group(1) if m else None


def page_price(html):
    """The price of the product data (JSON-LD) of an IKEA page."""
    for block in re.findall(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>', html, re.S):
        try:
            data = json.loads(block)
        except ValueError:
            continue
        for d in data if isinstance(data, list) else [data]:
            offers = d.get("offers") if d.get("@type") == "Product" else None
            offers = offers[0] if isinstance(offers, list) else offers
            if offers and (offers.get("price") or offers.get("lowPrice")):
                return float(offers.get("price") or offers["lowPrice"])
    return None


def read_stock(availabilities, stores):
    """{item number: {store code: units, 'delivery': bool}}"""
    out = {}
    for a in availabilities:
        item = out.setdefault(a["itemKey"]["itemNo"], {})
        code, option = a["classUnitKey"]["classUnitCode"], a.get("buyingOption", {})
        if code in stores:
            item[code] = option.get("cashCarry", {}).get("availability", {}).get("quantity", 0)
        elif code == "FR":
            item["delivery"] = bool(a.get("availableForHomeDelivery"))
    return out


def demo():
    assert item_no("https://www.ikea.com/fr/fr/p/dvala-x-00621250/") == "00621250"
    assert item_no("https://www.ikea.com/fr/fr/p/x-s12345678") == "12345678"
    ld = '<script type="application/ld+json">{"@type":"Product","offers":{"price":"7.99"}}</script>'
    assert page_price(ld) == 7.99 and page_price("<p>7,99</p>") is None
    stock = read_stock([
        {"itemKey": {"itemNo": "1"}, "classUnitKey": {"classUnitCode": "285"},
         "buyingOption": {"cashCarry": {"availability": {"quantity": 4}}}},
        {"itemKey": {"itemNo": "1"}, "classUnitKey": {"classUnitCode": "FR"}, "availableForHomeDelivery": False}],
        {"285": "V"})
    assert stock == {"1": {"285": 4, "delivery": False}}
    print("demo ok")


def main(args):
    stores = STORES
    if "--stores" in args:
        i = args.index("--stores")
        stores = {c: STORES.get(c, c) for c in args[i + 1].split(",")}
        del args[i:i + 2]
    products = [p for p in json.loads((SITE / "catalog.json").read_text(encoding="utf-8"))["products"]
                if not p.get("notice")]
    new = [{"id": item_no(a) or a[-30:], "url": a, "ikea_price": "new"} for a in args if a.startswith("http")]
    args = [a for a in args if not a.startswith("http")]
    unknown = set(args) - {p["id"] for p in products}
    if unknown:
        sys.exit(f"not in catalog.json: {', '.join(sorted(unknown))}")
    products = [p for p in products if p["id"] in args or not (args or new)] + new

    stock = {}
    numbers = [n for n in (item_no(p["url"]) for p in products) if n]
    for i in range(0, len(numbers), 20):
        _, raw = fetch(API.format(",".join(numbers[i:i + 20])), API_HEADERS)
        stock.update(read_stock(json.loads(raw).get("availabilities", []), stores))

    problems = 0
    print(f"{'product':<34}{'file':>7}{'IKEA':>7}  " + "".join(f"{n:>8}" for n in stores.values()) + "  delivery")
    for p in products:
        number, notes = item_no(p["url"]), []
        s = stock.get(number, {})
        try:
            final, html = fetch(p["url"])
            gone = not number or number not in final  # IKEA sends a dead product to its general list
            price = None if gone else page_price(html)
            if price is None:
                notes.append("GONE FROM ikea.fr" if gone else "NO PRICE READ, open the page")
        except (urllib.error.URLError, TimeoutError) as e:
            price = None
            notes.append(f"PAGE DOES NOT OPEN ({e})")
        if price is not None and p["ikea_price"] not in ("new", price):
            notes.append("PRICE MOVED")
        if not s:
            notes.append("NO STOCK DATA")
        elif not s.get("delivery") and not any(s.get(c) for c in stores):
            notes.append("CANNOT BE BOUGHT TODAY")
        elif not s.get("delivery"):
            notes.append("store only")
        problems += any(n != "store only" for n in notes)
        print(f"{p['id']:<34}{p['ikea_price']:>7}{price if price is not None else '?':>7}  "
              + "".join(f"{s.get(c, '-'):>8}" for c in stores)
              + f"  {'yes' if s.get('delivery') else 'NO':<9}{'; '.join(notes)}")
        time.sleep(0.3)  # a slow reader, not a load test
    print(f"\n{len(products)} products, {problems} to look at. Compare the stock with the units of purchase_cart.")
    return problems > 0


if __name__ == "__main__":
    if "--demo" in sys.argv:
        demo()
    else:
        sys.exit(main(sys.argv[1:]))
