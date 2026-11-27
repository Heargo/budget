"""Builds a standalone HTML page from the Design canvas artboard Main.dc.html.

The artboard uses a tiny template language ({{path}} holes, <sc-if>, <sc-for>,
onClick="{{fn}}") driven by `class Component extends DCLogic`. This script keeps
the markup and logic verbatim and adds a ~100-line runtime that renders them.
Usage: python3 build_maquette.py <Main.dc.html> <out.html>
"""
import re
import sys

src = open(sys.argv[1], encoding="utf-8").read()

helmet = re.search(r"<helmet>(.*?)</helmet>", src, re.S).group(1)
xdc = re.search(r"<x-dc>(.*)</x-dc>", src, re.S).group(1)
template = re.sub(r"<helmet>.*?</helmet>", "", xdc, flags=re.S).strip()
script = re.search(r"<script type=\"text/x-dc\"[^>]*>(.*?)</script>", src, re.S).group(1)

runtime = r"""
// ---- Mini runtime for the Design-canvas template format -------------------
class DCLogic {
  constructor(props) { this.props = props || {}; this.state = {}; }
  setState(patch) {
    Object.assign(this.state, typeof patch === 'function' ? patch(this.state) : patch);
    scheduleRender();
  }
  forceUpdate() { scheduleRender(); }
}

const HOLE = /\{\{\s*([^}]+?)\s*\}\}/g;
const WHOLE = /^\s*\{\{\s*([^}]+?)\s*\}\}\s*$/;

function lookup(path, scope) {
  path = path.trim();
  if (path === 'true') return true;
  if (path === 'false') return false;
  if (/^-?\d+(\.\d+)?$/.test(path)) return Number(path);
  let v = scope;
  for (const part of path.split('.')) {
    if (v == null) return undefined;
    v = v[part];
  }
  return v;
}

function interpolate(text, scope) {
  return text.replace(HOLE, (_, p) => { const v = lookup(p, scope); return v == null ? '' : String(v); });
}

function evalAttr(el, name, scope) {
  const raw = el.getAttribute(name);
  const m = raw && raw.match(WHOLE);
  return m ? lookup(m[1], scope) : raw;
}

function processChildren(node, scope, out) {
  for (const child of node.childNodes) processNode(child, scope, out);
}

function processNode(node, scope, out) {
  if (node.nodeType === Node.TEXT_NODE) {
    out.appendChild(document.createTextNode(interpolate(node.nodeValue, scope)));
    return;
  }
  if (node.nodeType !== Node.ELEMENT_NODE) return;
  const tag = node.localName;
  if (tag === 'sc-if') {
    if (evalAttr(node, 'value', scope)) processChildren(node, scope, out);
    return;
  }
  if (tag === 'sc-for') {
    const list = evalAttr(node, 'list', scope) || [];
    const as = node.getAttribute('as') || 'item';
    list.forEach((item, i) => {
      const inner = Object.create(scope);
      inner[as] = item;
      inner.$index = i;
      processChildren(node, inner, out);
    });
    return;
  }
  const el = node.cloneNode(false);
  for (const attr of [...node.attributes]) {
    const name = attr.name;
    if (name.startsWith('hint-')) { el.removeAttribute(name); continue; }
    if (!attr.value.includes('{{')) continue;
    const whole = attr.value.match(WHOLE);
    if (name.startsWith('on') && whole) {
      el.removeAttribute(name);
      const fn = lookup(whole[1], scope);
      let type = name.slice(2).toLowerCase();
      if (type === 'change' && (tag === 'input' || tag === 'textarea')) type = 'input';
      if (typeof fn === 'function') el.addEventListener(type, fn);
      continue;
    }
    const value = whole ? lookup(whole[1], scope) : interpolate(attr.value, scope);
    el.setAttribute(name, value == null ? '' : String(value));
    if (name === 'value' && 'value' in el) el.value = value == null ? '' : String(value);
  }
  if (tag === 'template') { out.appendChild(el); return; }
  processChildren(node.content || node, scope, el);
  if (tag === 'input' && el.hasAttribute('value')) el.value = el.getAttribute('value');
  out.appendChild(el);
}

let component;
let pending = false;
const root = document.getElementById('app');
const tpl = document.getElementById('tpl');

function scheduleRender() {
  if (pending) return;
  pending = true;
  queueMicrotask(() => { pending = false; render(); });
}

function render() {
  // Keep focus, caret and scroll positions across re-renders.
  const inputs = [...root.querySelectorAll('input')];
  const focusIndex = inputs.indexOf(document.activeElement);
  const caret = focusIndex >= 0 ? [document.activeElement.selectionStart, document.activeElement.selectionEnd] : null;
  const scrollers = [...root.querySelectorAll('*')].filter(e => e.scrollTop || e.scrollLeft)
    .map(e => [domPathOf(e), e.scrollTop, e.scrollLeft]);

  const frag = document.createDocumentFragment();
  processChildren(tpl.content, component.renderVals(), frag);
  root.replaceChildren(frag);

  for (const [path, top, left] of scrollers) {
    const e = byPath(path);
    if (e) { e.scrollTop = top; e.scrollLeft = left; }
  }
  if (focusIndex >= 0) {
    const el = root.querySelectorAll('input')[focusIndex];
    if (el) { el.focus(); try { if (caret && el.type === 'text') el.setSelectionRange(caret[0], caret[1]); } catch (_) {} }
  }
}

function domPathOf(el) {
  const path = [];
  while (el && el !== root) { path.unshift([...el.parentNode.children].indexOf(el)); el = el.parentNode; }
  return path;
}
function byPath(path) {
  let el = root;
  for (const i of path) { el = el && el.children[i]; }
  return el;
}

function start(props) {
  component = new Component(props);
  render();
}
"""

page = f"""<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Budget · maquette</title>
{helmet.strip()}
<style>
  html, body {{ margin: 0; min-height: 100%; }}
  body {{ background: #E9E9EC; display: flex; flex-direction: column; align-items: center; gap: 16px; padding: 24px 16px 40px; box-sizing: border-box; font-family: 'Poppins', system-ui, sans-serif; color: #141416; }}
  .frame {{ width: 390px; height: 844px; border-radius: 44px; overflow: hidden; box-shadow: 0 30px 80px rgba(20,20,22,0.25); background: #fff; flex: none; }}
  .meta {{ max-width: 390px; font-size: 12px; color: #55555D; text-align: center; line-height: 1.5; }}
  .meta h1 {{ font-size: 16px; margin: 0 0 4px; color: #141416; }}
  @media (max-width: 430px) {{ body {{ padding: 0; }} .frame {{ border-radius: 0; width: 100vw; height: 100vh; box-shadow: none; }} .meta {{ display: none; }} }}
</style>
</head>
<body>
<div class="meta">
  <h1>Budget · maquette interactive</h1>
  Navigation par la barre du bas ; palette dans Réglages (icône curseurs). Données fictives, date figée au 27/11/2026.
  Source : <code>docs/product/maquette/index.html</code> (généré depuis le canevas de design, logique d'origine conservée).
</div>
<div class="frame"><div id="app"></div></div>
<template id="tpl">
{template}
</template>
<script>
{runtime}
{script.strip()}
start({{ palette: new URLSearchParams(location.search).get('palette') || 'pastel',
         start: new URLSearchParams(location.search).get('screen') || 'dash' }});
</script>
</body>
</html>
"""
open(sys.argv[2], "w", encoding="utf-8").write(page)
print("written", len(page), "bytes")
