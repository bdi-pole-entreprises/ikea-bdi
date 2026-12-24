"""The checks of closing a cycle and opening the next one. It only reads.

    python cycle_check.py before --label 2027-28-S8 --save before.json   can this cycle be closed?
    python cycle_check.py after  --label 2027-28-S8 --saved before.json  did the reset do exactly that?
    python cycle_check.py open   [--saved before.json]                   can the site be opened?
    python cycle_check.py demo                                           self-check, touches nothing

    --sql          only prints the query, for the SQL Editor
    --file x.json  uses the result copied from the SQL Editor

`open` runs with the site still closed: opening is the last step. Exit code 1 when a line says FAIL.
The saved file has counts and no personal data. Keep it until the new cycle is open.
"""
import argparse
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

from cart_list import ask_database, payload
from status import SITE, constant

# `md5` proves that the rows arrived unchanged, and not only that there are as many.
SQL = """select jsonb_build_object('products', '[]'::jsonb,
  'orders', (select count(*) from public.orders),
  'total', (select coalesce(sum((items->>'total_charged')::numeric), 0) from public.orders),
  'md5', (select md5(coalesce(string_agg(to_jsonb(o)::text, '' order by o.user_id), '')) from public.orders o),
  'confirmed_not_paid', (select count(*) from public.orders where order_confirmed and not paid),
  'paid_not_collected', (select count(*) from public.orders where paid and collected_at is null),
  'cash_not_in_safe', (select count(*) from public.orders where payment_method = 'cash' and cash_in_safe_at is null),
  'archive', (select coalesce(jsonb_object_agg(cycle, x), '{}') from (
      select cycle, jsonb_build_object('orders', count(*), 'total', coalesce(sum((items->>'total_charged')::numeric), 0),
        'md5', md5(string_agg((to_jsonb(a) - 'cycle' - 'archived_at')::text, '' order by a.user_id))) as x
      from public.orders_archive a group by cycle) c),
  'versions', (select coalesce(jsonb_agg(distinct items->>'catalog_version'), '[]') from public.orders_archive),
  'admins', (select count(*) from public.admins),
  'admin_accounts', (select count(*) from auth.users u where lower(u.email) in (select lower(email) from public.admins)),
  'student_accounts', (select count(*) from auth.users u where lower(coalesce(u.email, '')) not in (select lower(email) from public.admins)),
  'corrected', (select count(*) from public.products where corrected_price is not null),
  'open', (select coalesce(deadline > now(), true) from public.settings),
  'deadline_paris', (select to_char(deadline at time zone 'Europe/Paris', 'DD MM YYYY HH24:MI') from public.settings),
  'cap', (select max_per_person from public.settings), 'fee', (select delivery_fee_rate from public.settings)
) as payload;
"""


def page():
    """The values of the cycle written in the page."""
    html = (SITE / "index.html").read_text(encoding="utf-8")
    return {"reference": constant(html, "PAY_REF_PREFIX"),
            "titles": re.findall(r"hero_eyebrow(?:\"[^>]*>|:')([^<']+)", html),
            "whatsapp": sorted(set(re.findall(r"https://chat\.whatsapp\.com/\w+", html))),
            "iban": constant(html, "PAY_IBAN"), "holder": constant(html, "PAY_BENEFICIARY"),
            "cap": float(constant(html, "MAX_PER_PERSON")), "fee": float(constant(html, "DELIVERY_FEE_RATE")),
            "version": json.loads((SITE / "catalog.json").read_text(encoding="utf-8"))["version"]}


def before(d, label):
    used = label in d["archive"]
    return [
        ("FAIL" if used else "OK", f"the label {label} is " + (f"ALREADY USED. Used ones: {sorted(d['archive'])}" if used else "new")),
        ("FAIL" if d["open"] else "OK", f"the site is {'OPEN: close it first' if d['open'] else 'closed'} ({d['deadline_paris']} Paris)"),
        ("OK" if d["orders"] else "FAIL", f"{d['orders']} orders to archive, {d['total']} EUR"
            + ("" if d["orders"] else ". There is nothing to close: a first cycle needs no reset")),
        ("OK" if d["admin_accounts"] else "FAIL", f"{d['admins']} admins, {d['admin_accounts']} with an account. "
            f"The reset deletes the other {d['student_accounts']} accounts"),
        ("WARN" if d["confirmed_not_paid"] else "OK", f"{d['confirmed_not_paid']} confirmed orders are not paid"),
        ("WARN" if d["paid_not_collected"] else "OK", f"{d['paid_not_collected']} paid orders are not collected"),
        ("WARN" if d["cash_not_in_safe"] else "OK", f"{d['cash_not_in_safe']} cash payments are not in the safe"),
    ]


def after(d, label, b):
    new = d["archive"].get(label, {"orders": 0, "total": 0, "md5": None})
    lost = [c for c, x in b["archive"].items() if d["archive"].get(c) != x]
    return [
        ("OK" if new["orders"] == b["orders"] else "FAIL", f"{new['orders']} orders under {label}, there were {b['orders']}"),
        ("OK" if float(new["total"]) == float(b["total"]) else "FAIL", f"{new['total']} EUR archived, there were {b['total']}"),
        ("OK" if new["md5"] == b["md5"] else "FAIL", "every archived order is identical to the original"
            if new["md5"] == b["md5"] else "the archived orders are NOT identical to the originals"),
        ("FAIL" if lost else "OK", f"older cycles changed: {lost}" if lost else f"the {len(b['archive'])} older cycles are untouched"),
        ("FAIL" if d["orders"] else "OK", f"{d['orders']} orders left in the table orders"),
        ("FAIL" if d["student_accounts"] else "OK", f"{d['student_accounts']} accounts of students left"),
        ("OK" if d["admin_accounts"] == b["admin_accounts"] else "FAIL", f"{d['admin_accounts']} admin accounts, there were {b['admin_accounts']}"),
        ("FAIL" if d["corrected"] else "OK", f"{d['corrected']} corrected prices left"),
        ("FAIL" if d["open"] else "OK", "the site is OPEN before the rehearsal: put the date in the past" if d["open"] else "the site is still closed"),
    ]


def ready(d, p, old):
    years = {tuple(re.findall(r"\d{2,4}", t)) for t in p["titles"]}
    out = [
        ("FAIL" if d["orders"] else "OK", f"{d['orders']} orders in the table orders" + (": delete the ones of the rehearsal" if d["orders"] else "")),
        ("FAIL" if d["open"] else "OK", "the site is ALREADY OPEN" if d["open"] else "the site is closed: opening it is the last step"),
        ("OK" if d["admin_accounts"] else "FAIL", f"{d['admin_accounts']} of {d['admins']} admins have signed in"),
        ("FAIL" if d["corrected"] else "OK", f"{d['corrected']} corrected prices of another cycle"),
        ("FAIL" if p["version"] in d["versions"] else "OK", f"catalogue version {p['version']}" + (" was ALREADY USED" if p["version"] in d["versions"] else "")),
        ("OK" if len(p["titles"]) == 3 and len(years) == 1 else "FAIL", f"titles of the page: {p['titles']}"),
        ("OK" if (float(d["cap"]), float(d["fee"])) == (p["cap"], p["fee"]) else "FAIL", f"cap and fee: table {d['cap']}, {d['fee']}; page {p['cap']}, {p['fee']}"),
    ]
    for key, name in (("reference", "payment reference"), ("whatsapp", "WhatsApp group")):
        same = old and old["page"][key] == p[key]
        out.append(("FAIL" if same else "OK" if old else "READ", f"{name}: {p[key]}" + (" is the one of the LAST cycle" if same else "")))
    if any("PUT_" in link for link in p["whatsapp"]):
        out.append(("FAIL", "the WhatsApp link of the page is still the placeholder"))
    out.append(("READ", f"the account of the BDI, the same every year: {p['iban']}, {p['holder']}"))
    return out


def demo():
    base = dict(orders=2, total=50, md5="x", confirmed_not_paid=0, paid_not_collected=0, cash_not_in_safe=0,
                archive={"A": {"orders": 1, "total": 9, "md5": "a"}}, versions=["v1"], admins=2, admin_accounts=2,
                student_accounts=2, corrected=1, open=False, deadline_paris="", cap=300, fee=0.05)
    bad = lambda lines: [i for i, (l, _) in enumerate(lines) if l == "FAIL"]
    assert bad(before(base, "B")) == [] and bad(before(base, "A")) == [0]
    assert bad(before({**base, "open": True, "admin_accounts": 0, "orders": 0}, "B")) == [1, 2, 3]
    done = {**base, "orders": 0, "student_accounts": 0, "corrected": 0,
            "archive": {**base["archive"], "B": {"orders": 2, "total": 50, "md5": "x"}}}
    assert bad(after(done, "B", base)) == [] and bad(after(base, "B", base)) == [0, 1, 2, 4, 5, 7]
    assert bad(after({**done, "archive": {"B": done["archive"]["B"]}, "open": True}, "B", base)) == [3, 8]
    p = dict(reference="R2", titles=["n 2027", "n 2027", "n 2027"], whatsapp=["w2"], iban="", holder="", cap=300.0, fee=0.05, version="v2")
    assert bad(ready(done, p, {"page": {"reference": "R1", "whatsapp": ["w1"]}})) == []
    assert len(bad(ready(done, {**p, "whatsapp": ["PUT_X"]}, None))) == 1
    assert bad(ready(done, {**p, "version": "v1", "titles": ["2026", "2027", "2027"]}, {"page": p})) == [4, 5, 7, 8]
    print("demo ok")


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("step", choices=("before", "after", "open", "demo"))
    for flag in ("--label", "--save", "--saved", "--file"):
        a.add_argument(flag)
    a.add_argument("--sql", action="store_true")
    a = a.parse_args()
    if a.step == "demo":
        sys.exit(demo())
    if a.sql:
        sys.exit(print(SQL))
    if a.step != "open" and not a.label:
        sys.exit("--label is missing: the name of the cycle being closed")
    if a.step == "after" and not a.saved:
        sys.exit("--saved is missing: the file that `before --save` wrote")
    old = json.loads(Path(a.saved).read_text(encoding="utf-8")) if a.saved else None
    d = payload(json.loads(Path(a.file).read_text(encoding="utf-8")) if a.file else ask_database(SQL))
    lines = {"before": lambda: before(d, a.label), "after": lambda: after(d, a.label, old["database"]),
             "open": lambda: ready(d, page(), old)}[a.step]()
    for level, text in lines:
        print(f"{level:<5} {text}")
    failed = sum(level == "FAIL" for level, _ in lines)
    if a.save and not failed:
        Path(a.save).write_text(json.dumps({"database": d, "page": page()}), encoding="utf-8")
        print(f"\nsaved in {a.save}")
    print(f"\n{failed} FAIL: STOP, nothing else is done until they are solved." if failed else "\nReady." + (
        " Read the WARN lines to the person." if any(l == "WARN" for l, _ in lines) else ""))
    sys.exit(failed > 0)
