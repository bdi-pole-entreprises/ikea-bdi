"""The final IKEA shopping list from the PAID orders, with the two amounts kept apart:
what the BDI pays IKEA, and what the students paid the BDI. It changes nothing.

    python cart_list.py                         asks the database with the Supabase CLI
    python cart_list.py --sql                   only prints the query, for the SQL Editor
    python cart_list.py --file result.json      uses the result copied from the SQL Editor
    python cart_list.py --cycle 2026-27         a closed cycle, from orders_archive
    python cart_list.py --without id,id         more products that are bought in the store. The OFTAST plates,
                                                soup plates and bowls are always left out: STORE_ONLY
    python cart_list.py --minus id=2,id=1       units taken from the BDI's stock, or bought loose
    python cart_list.py --out list.json         also saves the list for ikea_cart.js
    python cart_list.py --demo                  self-check, touches nothing

Exit code 1 when the numbers do not agree: do not fill the cart until they do.
"""
import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from ikea_check import item_no

ROOT = Path(__file__).resolve().parents[4]
SUPABASE = "supabase@2.109.1"
STORE_ONLY = {"30258913", "00318942", "80258915"}  # OFTAST plate, soup plate, bowl: IKEA never delivers them
PAIRS = {"40478189"}  # sold two by two online: IKEA rounds an odd number up without a word
# `view_units` and `view_cost` come from purchase_cart, a second path to the same figures.
SQL = """with lines as (
  select o.user_id, a->>'id' as id, (a->>'quantity')::int as q, (a->>'price_ikea')::numeric as ikea,
         (a->>'subtotal')::numeric as charged
    from {source} o cross join lateral jsonb_array_elements(o.items->'articles') a where o.paid {cycle}
), products_bought as (
  select l.id, sum(l.q) as units, count(distinct l.user_id) as people, sum(l.q * l.ikea) as ikea_frozen,
         p.real_price, p.ikea_url
    from lines l left join public.products p on p.id = l.id group by l.id, p.real_price, p.ikea_url
)
select jsonb_build_object(
  'products', (select coalesce(jsonb_agg(to_jsonb(b) order by b.id), '[]') from products_bought b),
  'charged_products', (select coalesce(sum(charged), 0) from lines),
  'orders', (select count(*) from {source} o where o.paid {cycle}),
  'units_in_orders', (select coalesce(sum((items->>'total_units')::int), 0) from {source} o where o.paid {cycle}),
  'fee', (select coalesce(sum((items->>'delivery_fee')::numeric), 0) from {source} o where o.paid {cycle}),
  'charged_total', (select coalesce(sum((items->>'total_charged')::numeric), 0) from {source} o where o.paid {cycle}),
  'confirmed_not_paid', (select count(*) from {source} o where o.order_confirmed and not o.paid {cycle}),
  'view_units', {view_units}, 'view_cost', {view_cost}
) as payload;
"""


def build_sql(cycle):
    if cycle and not re.fullmatch(r"[\w-]+", cycle):
        sys.exit("the label of a cycle has only letters, figures and dashes")
    return SQL.format(
        source="public.orders_archive" if cycle else "public.orders",
        cycle=f"and o.cycle = '{cycle}'" if cycle else "",
        view_units="null" if cycle else "(select coalesce(sum(units), 0) from public.purchase_cart)",
        view_cost="null" if cycle else "(select coalesce(sum(cost_ikea_eur), 0) from public.purchase_cart)")


def ask_database(sql):
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "cart.sql"
        f.write_text(sql, encoding="utf-8")
        r = subprocess.run(["npx", "--yes", SUPABASE, "db", "query", "--linked", "-f", str(f)], cwd=ROOT,
                           capture_output=True, text=True, encoding="utf-8", shell=sys.platform == "win32")
    if r.returncode or "{" not in r.stdout:
        sys.exit(f"The database did not answer:\n{(r.stderr or r.stdout)[-600:]}\n"
                 "Login expired? The person runs `npx supabase login`. Or use --sql and --file.")
    return json.loads(r.stdout[r.stdout.index("{"):])


def payload(data):
    """The object, from the CLI wrapper, from a list of rows or alone."""
    while not (isinstance(data, dict) and "products" in data):
        if isinstance(data, str):
            data = json.loads(data)
        elif isinstance(data, list):
            data = data[0]
        else:
            data = data.get("payload") or data["rows"]
    return data


def build(p, without=(), minus=None):
    """(list for the cart, products left out, errors)"""
    minus, cart, left, errors = dict(minus or {}), {}, [], []
    ids = {x["id"] for x in p["products"]}
    errors += [f"{i}: is not in any paid order" for i in sorted((set(without) | set(minus)) - ids)]
    for x in p["products"]:
        units, ref = int(x["units"]), item_no(x["ikea_url"] or "")
        if not ref or x["real_price"] is None:
            errors.append(f"{x['id']}: ordered and paid, but the table products has no link or price for it")
            continue
        stock = min(units, minus.get(x["id"], 0))
        store = units - stock if x["id"] in without or ref in STORE_ONLY else 0
        out = stock + store
        if minus.get(x["id"], 0) > units:
            errors.append(f"{x['id']}: you take out {minus[x['id']]} and only {units} were ordered")
        for n, why in ((store, "BUY IN THE STORE"), (stock, "TAKEN OUT WITH --minus")):
            if n:
                left.append((x["id"], ref, why, n, float(x["real_price"])))
        if units > out:
            if ref in cart:
                errors.append(f"{x['id']} and {cart[ref]['id']}: the same IKEA number {ref}")
            cart[ref] = {"id": x["id"], "units": units - out, "price": float(x["real_price"])}
    ordered = sum(int(x["units"]) for x in p["products"])
    if ordered != p["units_in_orders"]:
        errors.append(f"the lines add up to {ordered} units and the orders say {p['units_in_orders']}")
    frozen = round(sum(float(x["ikea_frozen"]) for x in p["products"]), 2)
    if p.get("view_units") is not None and (p["view_units"], round(float(p["view_cost"]), 2)) != (ordered, frozen):
        errors.append(f"purchase_cart says {p['view_units']} units and {p['view_cost']} EUR, the orders {ordered} and {frozen}")
    if abs(float(p["charged_products"]) + float(p["fee"]) - float(p["charged_total"])) > 0.01 * max(1, p["orders"]):
        errors.append("products charged + delivery fee is not the total charged")
    return cart, left, errors


def money(cart):
    return round(sum(c["units"] * c["price"] for c in cart.values()), 2)


def demo():
    p = {"products": [
        {"id": "a", "units": 3, "ikea_frozen": 2.97, "real_price": 0.99, "ikea_url": "https://x/a-00000001/"},
        {"id": "b", "units": 2, "ikea_frozen": 15.98, "real_price": 7.99, "ikea_url": "https://x/b-00000002/"}],
        "charged_products": 19, "fee": 0.95, "charged_total": 19.95, "orders": 1, "units_in_orders": 5,
        "view_units": 5, "view_cost": 18.95}
    cart, left, errors = build(p)
    assert not errors and not left and money(cart) == 18.95
    cart, left, errors = build(p, without=["b"], minus={"a": 1})
    assert not errors and cart == {"00000001": {"id": "a", "units": 2, "price": 0.99}} and len(left) == 2
    plates = {**p, "products": [{**p["products"][0], "ikea_url": "https://x/oftast-30258913/"}, p["products"][1]]}
    cart, left, errors = build(plates, minus={"a": 1})  # no --without: the plates stay out by themselves
    assert not errors and list(cart) == ["00000002"] and [x[2:4] for x in left] == [("BUY IN THE STORE", 2), ("TAKEN OUT WITH --minus", 1)]
    assert build({**p, "units_in_orders": 6})[2] and build({**p, "view_units": 4})[2]
    assert build(p, without=["zz"])[2] and build(p, minus={"a": 9})[2]
    assert build({**p, "products": [{**p["products"][0], "ikea_url": None}, p["products"][1]]})[2]
    assert payload([{"payload": json.dumps(p)}]) == payload({"rows": [{"payload": p}]}) == p
    print("demo ok")


if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for flag in ("--file", "--cycle", "--out"):
        a.add_argument(flag)
    for flag in ("--without", "--minus"):
        a.add_argument(flag, default="")
    for flag in ("--sql", "--demo"):
        a.add_argument(flag, action="store_true")
    a = a.parse_args()
    if a.demo:
        sys.exit(demo())
    if a.sql:
        sys.exit(print(build_sql(a.cycle)))
    data = payload(json.loads(Path(a.file).read_text(encoding="utf-8")) if a.file else ask_database(build_sql(a.cycle)))
    cart, left, errors = build(data, [x for x in a.without.split(",") if x],
                               {k: int(v) for k, v in (x.split("=") for x in a.minus.split(",") if x)})

    print(f"{'IKEA number':<13}{'product':<34}{'units':>6}{'price':>8}{'line':>10}")
    for ref, c in cart.items():
        print(f"{ref[:3]}.{ref[3:6]}.{ref[6:]:<5}{c['id']:<34}{c['units']:>6}{c['price']:>8.2f}{c['units'] * c['price']:>10.2f}")
    for i, ref, why, units, price in left:
        print(f"{ref[:3]}.{ref[3:6]}.{ref[6:]:<5}{i:<34}{units:>6}{price:>8.2f}   NOT IN THE CART: {why}")
    outside = round(sum(u * price for *_, u, price in left), 2)
    frozen = round(sum(float(x["ikea_frozen"]) for x in data["products"]), 2)
    cost = round(money(cart) + outside, 2)
    print(f"\nTHE CART: {len(cart)} products, {sum(c['units'] for c in cart.values())} units")
    print(f"\nWHAT THE BDI PAYS IKEA, at IKEA's prices\n  {money(cart):>10.2f} EUR  in the cart. THIS is the number the cart must show, before delivery")
    if left:
        print(f"  {outside:>10.2f} EUR  outside the cart (store or stock)")
    if abs(cost - frozen) > 0.005:
        print(f"  {cost - frozen:>+10.2f} EUR  because IKEA moved prices after people ordered")
    print(f"\nWHAT THE {data['orders']} STUDENTS PAID THE BDI. Never compare it with the cart\n"
          f"  {float(data['charged_products']):>10.2f} EUR  products, at the rounded prices\n"
          f"  {float(data['fee']):>10.2f} EUR  delivery fee\n  {float(data['charged_total']):>10.2f} EUR  total\n"
          f"\n  {float(data['charged_total']) - cost:>10.2f} EUR  left for the truck and the surprises")
    for ref in PAIRS & set(cart):
        if cart[ref]["units"] % 2:
            errors.append(f"{cart[ref]['id']} is sold in pairs online: add --minus {cart[ref]['id']}=1 and buy one in the store")
    if data["confirmed_not_paid"]:
        print(f"\nCAREFUL: {data['confirmed_not_paid']} confirmed orders are not paid, so they are NOT in this list.")
    if a.out:
        Path(a.out).write_text(json.dumps(cart), encoding="utf-8")
        print(f"\nsaved in {a.out}")
    print("\nTHE NUMBERS DO NOT AGREE:\n  " + "\n  ".join(errors) if errors else "\nThe numbers agree.")
    sys.exit(bool(errors))
