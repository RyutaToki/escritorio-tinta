// Tinta para la tienda y la comunidad de Steam.
// Sus clases cambian con cada versión de la web, así que en vez de selectores fijos se buscan los
// elementos pintados con los azules de Steam y se recolorean con la paleta de Tinta.
(() => {
  if (!/^(store\.steampowered\.com|steamcommunity\.com)$/.test(location.hostname)) return;
  if (window.__tintaSteam) return;
  window.__tintaSteam = true;

  const ACENTO = '#e2582c', ACENTO_CLARO = '#f08a5d', PANEL = '#1c1a1e', FONDO = '#141216';
  const parse = c => { const m = /rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?/.exec(c); return m && { r: +m[1], g: +m[2], b: +m[3], a: m[4] === undefined ? 1 : +m[4] }; };
  // Azul de Steam: domina el azul y con algo de saturación (no toca grises ni colores de juegos raros)
  const azul = c => c && c.a > 0.05 && c.b >= c.g && (c.b > 60 && c.b - c.r > 40 || c.b > 35 && c.b < 110 && c.b - c.r > 18);
  const claro = c => (c.r * 299 + c.g * 587 + c.b * 114) / 1000 > 110;

  function teñir(el) {
    if (!(el instanceof HTMLElement) || el.dataset.tinta) return;
    if (el.closest('img,video,canvas,svg image')) return;
    const cs = getComputedStyle(el);
    const r = el.getBoundingClientRect();
    const pequeño = r.width * r.height < 60000 && r.height < 120;   // botones, etiquetas, pastillas
    const bg = parse(cs.backgroundColor);
    if (azul(bg)) el.style.setProperty('background-color', claro(bg) && pequeño ? ACENTO : (bg.a < 1 ? `rgba(28,26,30,${bg.a})` : PANEL), 'important');
    const img = cs.backgroundImage;
    if (img.includes('gradient(') && !img.includes('url(')) {
      const stops = img.match(/rgba?\([^)]*\)/g) || [];
      if (stops.some(s => azul(parse(s)))) {
        const cs2 = stops.map(parse).filter(Boolean);
        const brillante = cs2.some(c => azul(c) && claro(c) && c.a > 0.6);
        // Alfa medio del degradado: si era una capa translúcida (p. ej. sobre una portada) se mantiene translúcida
        const alfa = cs2.reduce((s, c) => s + c.a, 0) / cs2.length;
        el.style.setProperty('background-image', 'none', 'important');
        if (el === document.body) el.style.setProperty('background-color', FONDO, 'important');
        else if (brillante && pequeño) el.style.setProperty('background-color', ACENTO, 'important');
        else el.style.setProperty('background-color', alfa > 0.95 ? PANEL : `rgba(28,26,30,${alfa.toFixed(2)})`, 'important');
      }
    }
    const fg = parse(cs.color);
    if (azul(fg) && claro(fg)) el.style.setProperty('color', ACENTO_CLARO, 'important');
    const bb = parse(cs.borderBottomColor);
    if (azul(bb) && claro(bb) && parseFloat(cs.borderBottomWidth) > 0) el.style.setProperty('border-bottom-color', ACENTO, 'important');
    el.dataset.tinta = '1';
  }

  const pasar = raíz => { teñir(raíz); raíz.querySelectorAll && raíz.querySelectorAll('*').forEach(teñir); };
  const pendientes = new Set();
  let programado = false;
  const vaciar = () => { programado = false; for (const n of pendientes) pasar(n); pendientes.clear(); };
  const programar = () => { if (!programado) { programado = true; (window.requestIdleCallback || setTimeout)(vaciar, { timeout: 300 }); } };

  const empezar = () => {
    document.documentElement.style.setProperty('background-color', FONDO);
    pasar(document.body);
    new MutationObserver(ms => {
      for (const m of ms) for (const n of m.addedNodes) if (n.nodeType === 1) pendientes.add(n);
      if (pendientes.size) programar();
    }).observe(document.body, { childList: true, subtree: true });
    // Algunos estilos llegan tarde (hojas cargadas después): segunda pasada completa
    setTimeout(() => { document.querySelectorAll('[data-tinta]').forEach(e => delete e.dataset.tinta); pasar(document.body); }, 2500);
  };
  document.readyState === 'loading' ? document.addEventListener('DOMContentLoaded', empezar) : empezar();
})();
