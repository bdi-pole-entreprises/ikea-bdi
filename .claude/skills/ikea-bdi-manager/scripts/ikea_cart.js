// Fills and checks the IKEA cart. Paste this whole file ONCE in the page
// https://www.ikea.com/fr/fr/shoppingcart/ and, after each reload, only: eval(sessionStorage.cart)
//   await ADD('30258913', 56)   adds ONE product. RELOAD before each product: after some thirty adds in the
//                               same page the menu stops opening, without any error.
//   await CHECK(list)           compares the whole cart with the list saved by `cart_list.py --out`.
//   await SET('30258913', 40)   writes the target quantity of a product that is already there.
//   await READ()                what the cart holds.
// ADD returns 'ok' or the word of the step where it stopped. After anything else than 'ok', reload and
// READ() first: a blind retry adds the product twice.
const CART = () => {
  const s = ms => new Promise(r => setTimeout(r, ms));
  const w = async (f, m) => { const t = Date.now();
    while (Date.now() - t < m) { const v = f(); if (v) return v; await s(200); } return null; };
  const STEP = '[class*=quantity-stepper__input]', REF = /(?<!\d)\d{3}\.\d{3}\.\d{2}(?!\d)/g;
  const OPEN = '.cart-ingka-modal-wrapper--open', ADDREF = "Ajouter par la référence de l'article";
  const txt = e => (e.textContent || '').replace(/\s+/g, ' ').trim();
  const num = t => parseFloat(t.replace(/\s/g, '').replace(',', '.'));
  // Prices are read from the elements that hold a price and nothing else: in the text of a row they run into
  // the name before them, as in "25 cm1,77 €". IKEA drops the last zero: "23,7 €".
  const prices = root => [...root.querySelectorAll('*')].map(txt).filter(t => /^\d[\d\s]*(,\d+)?\s*€$/.test(t)).map(num);
  const setNative = (el, val) => {
    // React ignores a plain assignment, so the native setter is called and the events sent by hand.
    Object.getOwnPropertyDescriptor(Object.getPrototypeOf(el), 'value').set.call(el, String(val));
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
  };
  const innermost = (root, text) => [...root.querySelectorAll('span,div,button')].filter(e => txt(e) === text).pop();

  window.ADD = async (ref, qty) => {
    // An empty cart shows the option on the page; a cart with products hides it in the menu.
    let option = innermost(document, ADDREF);
    if (!option) {
      const menu = [...document.querySelectorAll('button')].find(b => b.getAttribute('aria-label') === 'Menu du panier');
      if (!menu) return 'NOMENU';
      menu.click();
      option = await w(() => { const x = document.querySelector(OPEN); return x && innermost(x, ADDREF); }, 8000);
    }
    if (!option) return 'NOOPT';
    (option.closest('button') || option.closest('[class*=list-view-item]') || option).click();
    const i = await w(() => document.querySelector('#productid-input'), 8000);
    if (!i) return 'NOINPUT';
    const box = i.closest('[role=dialog]') || i.closest(OPEN);  // each row of the cart has the same field
    setNative(i, ref); await s(700);
    setNative(box.querySelector(STEP), qty); await s(700);
    const b = [...box.querySelectorAll('button')].find(x => /Ajouter au panier/i.test(txt(x)));
    if (!b || b.disabled) return 'DISABLED';
    b.click();
    return (await w(() => !document.querySelector('#productid-input'), 15000)) ? 'ok' : 'NOTCLOSED';
  };

  // One entry per quantity field, paired with its own reference: the first ancestor that holds exactly one.
  const rows = () => [...document.querySelectorAll(STEP)].map(input => {
    let e = input;
    while (e && !(txt(e).match(REF) || []).length) e = e.parentElement;
    const refs = [...new Set((e && txt(e).match(REF)) || [])];
    if (refs.length !== 1 || e.querySelectorAll(STEP).length !== 1) return { error: 'field without its own reference' };
    const t = txt(e), pack = t.match(/par lots de (\d+)/i);
    return { ref: refs[0].replace(/\./g, ''), units: Number(input.value), prices: [...new Set(prices(e))],
      soldBy: pack ? Number(pack[1]) : 1, noDelivery: /indisponible à la livraison/i.test(t), input };
  });
  window.READ = async () => { await w(() => document.querySelector(STEP), 15000); return rows().map(({ input, ...r }) => r); };

  window.SET = async (ref, qty) => {
    const r = rows().find(x => x.ref === ref);
    if (!r) return 'NOTHERE';
    if (r.input.readOnly) return 'SOLD IN PACKS: use its + and - buttons';
    setNative(r.input, qty);
    r.input.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', keyCode: 13, bubbles: true }));
    r.input.blur(); await s(2500);
    return `now ${rows().find(x => x.ref === ref)?.units}. Reload and read it again`;
  };

  window.CHECK = async list => {
    const cart = await READ(), bad = [], seen = {};
    for (const r of cart) {
      if (r.error) { bad.push(r.error); continue; }
      const want = list[r.ref];
      if (seen[r.ref]) bad.push(`${r.ref} is twice in the cart`);
      seen[r.ref] = r;
      if (!want) { bad.push(`EXTRA ${r.ref}: ${r.units} units that nobody ordered`); continue; }
      if (r.units !== want.units) bad.push(`UNITS ${want.id} ${r.ref}: cart ${r.units}, list ${want.units}${r.soldBy > 1 ? `, sold by ${r.soldBy} online` : ''}`);
      if (!r.prices.some(p => Math.abs(p - r.units * want.price) < 0.005)) bad.push(`PRICE ${want.id} ${r.ref}: list ${want.price} each, cart ${r.prices.join(' or ')}`);
      if (r.noDelivery) bad.push(`NO DELIVERY ${want.id} ${r.ref}`);
    }
    for (const ref in list) if (!seen[ref]) bad.push(`MISSING ${list[ref].id} ${ref}: ${list[ref].units} units`);
    // "Produits" is also a menu of the page: the good one has a price beside it.
    const total = [...document.querySelectorAll('span,div,p,dt')].filter(e => /^(Prix des p|P)roduits$/.test(txt(e)))
      .map(e => prices(e.closest('tr') || e.parentElement)[0]).find(p => p !== undefined);
    const expected = Object.values(list).reduce((t, p) => t + p.units * p.price, 0);
    const out = { products: `${cart.length} in the cart, ${Object.keys(list).length} in the list`,
      units: `${cart.reduce((t, r) => t + (r.units || 0), 0)} in the cart, ${Object.values(list).reduce((t, p) => t + p.units, 0)} in the list`,
      money: `${total?.toFixed(2) ?? '?'} in the cart, ${expected.toFixed(2)} in the list (IKEA prices)` };
    if (total === undefined) bad.push('no "Produits" amount found in the summary: read it by eye');
    else if (Math.abs(total - expected) > 0.005) bad.push(`TOTAL: ${(total - expected).toFixed(2)} EUR of difference`);
    return { ...out, verdict: bad.length ? bad : 'EVERYTHING AGREES' };
  };
};
sessionStorage.cart = '(' + CART + ')()'; eval(sessionStorage.cart); Object.keys({ ADD, READ, SET, CHECK })
