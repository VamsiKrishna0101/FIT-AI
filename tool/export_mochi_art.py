"""Turns the approved Mochi drawings (artifacts/mochi-design/cute-v2/kit.js)
into lib/features/mochi/mochi_drawings.g.dart, which the app paints as vectors.

    python tool/export_mochi_art.py

Needs Playwright and Chrome: a real browser resolves the SVG for us.
"""
import json
from pathlib import Path

from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent.parent
KIT = HERE.parent / 'artifacts/mochi-design/cute-v2/kit.js'
OUT = HERE / 'lib/features/mochi/mochi_drawings.g.dart'
CHROME = r'C:\Program Files\Google\Chrome\Application\chrome.exe'
SHOP = HERE / 'assets/mochi/shop_catalog.json'
RANKS = ['D', 'C', 'B', 'A', 'S', 'SS']

WALK = r'''([looks, scenes, ranks]) => {
  // Skin colours leave as s0..s3, so one drawing serves every flavour.
  const skin = ['#010001', '#010002', '#010003', '#010004'];
  for (const k in Mochi.SKIN) Mochi.SKIN[k] = skin;
  const num = v => +(+v).toFixed(2);
  const hex = c => {
    const m = c.match(/[\d.]+/g).map(Number);
    if (m[0] === 1 && m[1] === 0 && m[2] >= 1 && m[2] <= 4) return 's' + (m[2] - 1);
    return m.slice(0, 3).map(v => v.toString(16).padStart(2, '0')).join('');
  };
  const byRef = v => document.getElementById(v.match(/#([^")]+)/)[1]);
  const round = d => d.replace(/-?\d*\.\d+/g, v => String(+(+v).toFixed(1)));
  const shape = e => {
    const a = k => +(e.getAttribute(k) || 0);
    if (e.tagName === 'path') return round(e.getAttribute('d'));
    if (e.tagName === 'rect') {
      const [x, y, w, h, r] = [a('x'), a('y'), a('width'), a('height'), a('rx')];
      return r ? `M${x + r} ${y}H${x + w - r}A${r} ${r} 0 0 1 ${x + w} ${y + r}V${y + h - r}A${r} ${r} 0 0 1 ${x + w - r} ${y + h}H${x + r}A${r} ${r} 0 0 1 ${x} ${y + h - r}V${y + r}A${r} ${r} 0 0 1 ${x + r} ${y}Z`
        : `M${x} ${y}H${x + w}V${y + h}H${x}Z`;
    }
    const rx = a('rx') || a('r'), ry = a('ry') || a('r'), x = a('cx'), y = a('cy');
    return `M${num(x - rx)} ${y}A${rx} ${ry} 0 1 1 ${num(x + rx)} ${y}A${rx} ${ry} 0 1 1 ${num(x - rx)} ${y}Z`;
  };
  const paint = (e, v, alpha) => {
    if (v === 'none') return null;
    if (!v.startsWith('url')) return [hex(v), num(alpha)];
    const g = byRef(v), b = e.getBBox(), at = (k, d) => +(g.getAttribute(k) ?? d);
    const stops = [...g.querySelectorAll('stop')].map(s => {
      const c = getComputedStyle(s);
      return [num(s.getAttribute('offset')), hex(c.stopColor), num(c.stopOpacity * alpha)];
    });
    const box = [b.x, b.y, b.width, b.height].map(num);
    return g.tagName === 'radialGradient' ? ['r', box, [at('cx', .5), at('cy', .5), at('r', .5)], stops]
      : ['l', box, [at('x1', 0), at('y1', 0), at('x2', 1), at('y2', 0)], stops];
  };
  const matrix = e => {
    const t = e.transform?.baseVal.consolidate();
    if (!t) return null;
    const m = t.matrix; return [m.a, m.b, m.c, m.d, m.e, m.f].map(v => +v.toFixed(4));
  };
  function walk(e, alpha, sigma) {
    const c = getComputedStyle(e), out = [];
    // The bunny's z's are animated by the app instead.
    if (['defs', 'clipPath', 'filter'].includes(e.tagName) || e.closest('.zz')) return out;
    alpha *= +c.opacity;
    if (e.tagName === 'text') return [['t', e.textContent, +e.getAttribute('x'), +e.getAttribute('y'), parseFloat(c.fontSize), hex(c.fill)]];
    const wrap = (kids, m = matrix(e)) => {
      if (!kids.length) return [];
      const clip = c.clipPath.startsWith('url') ? shape(byRef(c.clipPath).firstElementChild) : 0;
      return m || clip ? [['g', m || 0, clip, kids]] : kids;
    };
    if (e.tagName === 'g' || e.tagName === 'svg') {
      if (e.dataset.face) return [['f', matrix(e)?.[5] ?? 0, e.dataset.face, e.dataset.ink.slice(1).toLowerCase(), e.dataset.blush.slice(1).toLowerCase()]];
      if (c.filter.startsWith('url')) sigma = +byRef(c.filter).firstElementChild.getAttribute('stdDeviation');
      const kids = [...e.children].flatMap(k => walk(k, alpha, sigma));
      const arm = /^arm[LR]$/.test(e.getAttribute('class') || '');
      if (arm) {
        const [a, x, y] = e.getAttribute('transform').match(/-?[\d.]+/g).map(Number);
        return [['a', x < 200 ? -1 : 1, y < 230 ? 1 : 0, x, y, kids]];
      }
      return wrap(kids);
    }
    const d = shape(e), blur = sigma || 0;
    const fill = paint(e, c.fill, alpha * c.fillOpacity);
    if (fill) out.push(['p', d, fill, blur]);
    if (c.stroke !== 'none') {
      const w = num(parseFloat(c.strokeWidth)), cap = c.strokeLinecap === 'round' ? 1 : 0;
      const dash = c.strokeDasharray === 'none' ? 0 : c.strokeDasharray.match(/[\d.]+/g).map(Number);
      if (c.stroke.startsWith('url') && byRef(c.stroke).tagName === 'pattern') {
        // The candy cane: a white tube with red bands.
        out.push(['s', d, ['ffffff', 1], blur, w, 1, 0], ['s', d, ['f4604f', 1], blur, w, 0, [9, 9]]);
      } else out.push(['s', d, paint(e, c.stroke, alpha * c.strokeOpacity), blur, w, cap, dash]);
    }
    return wrap(out);
  }
  const host = document.createElement('div'); document.body.append(host);
  const draw = (wear, flavour) => {
    const rank = wear.startsWith('rank-') ? wear.slice(5) : undefined;
    host.innerHTML = Mochi.mochi({ wear: rank ? 'none' : wear, rank, flavour, shadow: false });
    return JSON.stringify([...host.querySelector('svg').children].flatMap(k => walk(k, 1, 0)));
  };
  const out = {};
  for (const look of ['none', ...looks, ...ranks.map(r => 'rank-' + r)]) {
    const each = ['peach', 'matcha', 'ube', 'mango'].map(f => draw(look, f));
    if (each.every(v => v === each[0])) out[look] = each[0];
    else ['peach', 'matcha', 'ube', 'mango'].forEach((f, i) => out[look + '/' + f] = each[i]);
  }
  // Each look's scene: behind Mochi in the shop, and full screen.
  for (const look of scenes) {
    for (const [name, height] of [['scene', 462], ['tall', 852]]) {
      host.innerHTML = Mochi.scene(look, 393, height);
      out[name + '/' + look] = JSON.stringify([...host.querySelector('svg').children].flatMap(k => walk(k, 1, 0)));
    }
  }
  return out;
}'''


def main():
    kit = KIT.read_text(encoding='utf-8')
    shop = json.loads(SHOP.read_text(encoding='utf-8'))
    mark = 'return `<g transform="translate(0 ${dy})">'
    assert kit.count(mark) == 1
    kit = kit.replace(mark, 'return `<g data-face="${mood}" data-ink="${ink}" data-blush="${blush}" transform="translate(0 ${dy})">')
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=CHROME)
        page = browser.new_page()
        page.set_content('<body></body>')
        page.add_script_tag(content=kit + ';window.Mochi=Mochi')
        items = [i['slug'] for i in shop]
        art = page.evaluate(WALK, [[i for i in items if i != 'rank'], items, RANKS])
        browser.close()
    lines = ['// Generated by tool/export_mochi_art.py. Do not edit by hand.', '',
             '/// Mochi in each outfit, and the scene behind each one, as compact drawing steps.',
             'const mochiDrawings = <String, String>{']
    for key, value in art.items():
        assert "'" not in value and 'NaN' not in value and '\\' not in value, key
        json.loads(value)
        lines.append(f"  '{key}':\n      '{value}',")
    lines += ['};', '', "/// Each shop item's colour, from assets/mochi/shop_catalog.json.",
              'const mochiColours = <String, int>{',
              *(f"  '{i['slug']}': 0xff{i['colour']}," for i in shop)]
    OUT.write_text('\n'.join(lines) + '\n};\n', encoding='utf-8', newline='\n')
    print(len(art), 'drawings,', OUT.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
