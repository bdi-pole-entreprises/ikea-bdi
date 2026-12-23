"""Read-only health check of the IKEA x BDI site: files, database, access rules and live copy.

    python status.py              everything
    python status.py --offline    only the files on disk
    python status.py --demo       self-check of this script, touches nothing

It needs no login. The project URL and the public key are read from deploy/index.html, so it follows
the site to a new Supabase project by itself. Exit code 1 when a line says FAIL.
"""
import difflib
import json
import re
import sys
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parents[4]
SITE = ROOT / "deploy"
ALLOWED = {".html", ".json", ".webp", ".jpg", ".png", ".svg"}
failures = 0


def say(level, text):
    global failures
    failures += level == "FAIL"
    print(f"{level:<5} {text}")


def paris(utc):
    """UTC to Paris time by the EU rule. zoneinfo has no data on a bare Windows Python."""
    def last_sunday(month):
        d = datetime(utc.year, month, 31, 1, tzinfo=timezone.utc)
        return d - timedelta(days=(d.weekday() + 1) % 7)
    summer = last_sunday(3) <= utc < last_sunday(10)
    return utc.astimezone(timezone(timedelta(hours=2 if summer else 1)))


def get(url, headers=None, body=None):
    """(status, bytes). Status 0 means that nothing answered."""
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, headers={
        "User-Agent": "Mozilla/5.0", "Content-Type": "application/json", **(headers or {})})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, r.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()
    except OSError as e:
        return 0, str(e).encode()


def constant(html, name):
    m = re.search(rf"\b{name}\s*=\s*['\"]?([^'\";]+)", html)
    return m.group(1).strip() if m else None


def compare_products(rows, catalog):
    """The differences between the table `products` and catalog.json: (level, text)."""
    out = []
    db = {r["id"]: r for r in rows}
    js = {p["id"]: p for p in catalog["products"] if not p.get("notice")}
    for i in sorted(js.keys() - db.keys()):
        out.append(("FAIL", f"{i}: in catalog.json and not in the table products"))
    for i in sorted(db.keys() - js.keys()):
        out.append(("FAIL", f"{i}: in the table products and not in catalog.json"))
    for i in sorted(js.keys() & db.keys()):
        r, p = db[i], js[i]
        if float(r["real_price"]) != float(p["ikea_price"]):
            out.append(("WARN", f"{i}: real_price {r['real_price']} and ikea_price {p['ikea_price']} differ"))
        if (r["ikea_url"] or "").rstrip("/") != p["url"].rstrip("/"):
            out.append(("WARN", f"{i}: the IKEA link differs between the table and catalog.json"))
        if r["charged_price"] is None:
            out.append(("WARN", f"{i}: charged_price is empty, so the page computes it"))
        if r["corrected_price"] is not None:
            out.append(("INFO", f"{i}: corrected_price {r['corrected_price']} is what students pay now"))
        if not r["active"]:
            out.append(("INFO", f"{i}: hidden (active = false)"))
    return out


def netlify_line(line):
    """The lines Netlify writes by itself in a published page."""
    if ".netlify.app" in line:  # the address of the site is ours, and an old one must show
        return False
    return "netlify" in line.lower() or "/admin" in line or "admin.html" in line or not line.strip()


def stale_lines(disk, live):
    diff = difflib.unified_diff(disk.splitlines(), live.splitlines(), lineterm="", n=0)
    return [l for l in diff if l[:1] in "+-" and l[:3] not in ("+++", "---") and not netlify_line(l[1:])]


def check_files():
    print("\nFILES")
    index = (SITE / "index.html").read_text(encoding="utf-8")
    admin = (SITE / "admin.html").read_text(encoding="utf-8")
    url, key = constant(index, "SUPABASE_URL"), constant(index, "SUPABASE_ANON")
    same = (url, key) == (constant(admin, "SUPABASE_URL"), constant(admin, "SUPABASE_ANON"))
    say("OK" if same else "FAIL", "index.html and admin.html use the same Supabase project and key"
        if same else "index.html and admin.html point to DIFFERENT Supabase projects or keys")
    say("OK" if (key or "").startswith("sb_publishable_") else "FAIL", "the key in the page is a publishable one")
    secrets = [f.name for f in SITE.rglob("*") if f.suffix in (".html", ".json")
               and re.search(r"sb_secret_\w{8}|eyJ[\w-]{20,}\.", f.read_text(encoding="utf-8"))]
    say("FAIL" if secrets else "OK", f"secret or legacy key inside {secrets}: rotate it" if secrets
        else "no secret key inside deploy/")
    odd = [str(f.relative_to(SITE)) for f in SITE.rglob("*") if f.is_file() and
           (f.suffix not in ALLOWED or (f.suffix in (".html", ".json")
            and f.name not in ("index.html", "admin.html", "catalog.json")))]
    say("FAIL" if odd else "OK", f"files that must not be published: {odd}" if odd
        else "deploy/ holds only the files of the site")
    say("OK" if constant(index, "DEADLINE") == "null" else "FAIL",
        "the closing date is not written in index.html")
    print(f"INFO  payment reference: {constant(index, 'PAY_REF_PREFIX')} | "
          f"IBAN ends in {(constant(index, 'PAY_IBAN') or '')[-6:]} | "
          f"site title: {re.search(r'hero_eyebrow[^>]*>([^<]+)<', index).group(1)}")
    return index, admin, url, key


def check_database(index, url, key):
    print("\nDATABASE")
    h = {"apikey": key}
    code, raw = get(f"{url}/rest/v1/settings?select=*", h)
    if code != 200:
        say("FAIL", f"Supabase does not answer ({code or 'no connection'}): {raw[:120].decode(errors='replace')}")
        print("      A free project that nobody uses is PAUSED. Open its dashboard and press Resume project.")
        return
    s = json.loads(raw)[0]
    closing = datetime.fromisoformat(s["deadline"]).astimezone(timezone.utc)
    left = closing - datetime.now(timezone.utc)
    state = f"OPEN, {left.days} days left" if left > timedelta(0) else "CLOSED"
    say("INFO", f"orders are {state}. Closing date: {paris(closing):%d %m %Y %H:%M} Paris time")
    for column, name in (("max_per_person", "MAX_PER_PERSON"), ("delivery_fee_rate", "DELIVERY_FEE_RATE")):
        same = float(s[column]) == float(constant(index, name))
        say("OK" if same else "WARN", f"{column} = {s[column]}" + ("" if same else
            f", but the fallback {name} of index.html is {constant(index, name)}"))

    rows = json.loads(get(f"{url}/rest/v1/products?select=*", h)[1])
    catalog = json.loads((SITE / "catalog.json").read_text(encoding="utf-8"))
    found = compare_products(rows, catalog)
    for level, text in found:
        say(level, text)
    if not any(level != "INFO" for level, _ in found):
        say("OK", f"the {len(rows)} products are the same in the table and in catalog.json ({catalog['version']})")

    for table, texts in (("how_steps", ("title", "body")), ("faqs", ("question", "answer"))):
        rows = json.loads(get(f"{url}/rest/v1/{table}?select=*&active=is.true", h)[1])
        bad = [r["position"] for r in rows for t in texts for lang in ("fr", "en")
               if not r[f"{t}_{lang}"] or set(re.findall(r"\{\w+\}", r[f"{t}_{lang}"])) - {"{MAX}", "{RATE}"}]
        say("WARN" if bad else "OK", f"{table}: {len(rows)} texts" + (f", empty or wrong at {sorted(set(bad))}" if bad else ""))

    print("\nACCESS, seen by a stranger who has only the public key")
    for table in ("orders", "admins"):
        code, raw = get(f"{url}/rest/v1/{table}?select=*&limit=1", h)
        closed = code in (401, 403) or (code == 200 and json.loads(raw) == [])
        say("OK" if closed else "FAIL", f"{table}: " + ("nothing is readable" if closed else "READABLE. Close the site now"))
    for table in ("orders_archive", "purchase_cart", "purchase_breakdown", "purchase_totals"):
        code, _ = get(f"{url}/rest/v1/{table}?select=*&limit=1", h)
        say("OK" if code in (401, 403) else "FAIL", f"{table}: " +
            ("refused" if code in (401, 403) else f"expected a refusal, got {code}"))
    code, raw = get(f"{url}/rest/v1/rpc/is_admin", h, {})
    say("OK" if raw.strip() == b"false" else "FAIL", f"is_admin() = {raw[:60].decode()}")
    # Supabase lets a stranger call the function, and the function itself refuses with its own error (400).
    code, raw = get(f"{url}/rest/v1/rpc/set_collected", h, {"p_email": "nobody@example.invalid", "p_collected": True})
    refused = code in (401, 403) or b"not authorised" in raw
    say("OK" if refused else "FAIL", f"set_collected(): {'refused' if refused else f'NOT refused ({code})'}")


def check_live(index, admin):
    print("\nLIVE SITE against deploy/")
    m = re.search(r'class="site" href="(https://[^"]+)"', admin)
    if not m:
        return say("FAIL", "admin.html has no `Site` link, so the address of the site is unknown")
    site = m.group(1).rstrip("/")
    for name, disk in (("index.html", index), ("admin.html", admin)):
        code, raw = get(f"{site}/{'' if name == 'index.html' else name}")
        stale = stale_lines(disk, raw.decode("utf-8", "replace")) if code == 200 else []
        ok = code == 200 and not stale
        say("OK" if ok else "FAIL", f"{site} {name}: " + ("published as on disk" if ok else
            f"{len(stale)} lines differ, so it needs a deploy" if code == 200 else f"answers {code}"))
    code, raw = get(f"{site}/catalog.json")
    try:
        ok = code == 200 and json.loads(raw) == json.loads((SITE / "catalog.json").read_text(encoding="utf-8"))
    except ValueError:
        ok = False
    say("OK" if ok else "FAIL", "catalog.json: " + ("published as on disk" if ok else f"differs or is missing ({code})"))


def demo():
    for utc, expected in (((2027, 1, 31, 19), 20), ((2026, 8, 2, 18), 20), ((2027, 3, 28, 0, 59), 1),
                          ((2027, 3, 28, 1), 3), ((2026, 10, 25, 0, 59), 2), ((2026, 10, 25, 1), 2)):
        assert paris(datetime(*utc, tzinfo=timezone.utc)).hour == expected, utc
    row = dict(id="a", real_price=7.99, ikea_url="u/", charged_price=8, corrected_price=None, active=True)
    cat = {"products": [{"id": "a", "ikea_price": 7.99, "url": "u"}, {"id": "n", "notice": True}]}
    assert compare_products([row], cat) == []
    assert [l for l, _ in compare_products([{**row, "real_price": 9, "active": False}], cat)] == ["WARN", "INFO"]
    assert [l for l, _ in compare_products([{**row, "id": "b"}], cat)] == ["FAIL", "FAIL"]
    assert stale_lines("a\nb", "a\n<!-- Netlify -->\nb") == []
    assert stale_lines("a\nb", "a\nc") == ["-b", "+c"]
    assert len(stale_lines("https://new.netlify.app/admin.html", "https://old.netlify.app/admin.html")) == 2
    print("demo ok")


if __name__ == "__main__":
    if "--demo" in sys.argv:
        demo()
        sys.exit()
    index, admin, url, key = check_files()
    if "--offline" not in sys.argv:
        check_database(index, url, key)
        check_live(index, admin)
    print(f"\n{failures} FAIL" if failures else "\nNothing broken.")
    sys.exit(failures > 0)
