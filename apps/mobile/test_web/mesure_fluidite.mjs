// Mesure de fluidité de la version web dans Firefox (#233).
//
// Pilote le Firefox installé (pas celui de Playwright) par WebDriver BiDi,
// rejoue des gestes et compte les images affichées par seconde
// (requestAnimationFrame). 60 img/s : fluide ; sous 45 : saccadé à l'œil.
//
//   node mesure_fluidite.mjs                        sert apps/mobile/build/web
//   node mesure_fluidite.mjs --url <adresse>        vise une version déjà servie
//   DPR=2 L=1600 H=900 node mesure_fluidite.mjs     écran d'ordinateur portable « retina »
//
// Les coordonnées des gestes supposent la largeur par défaut (430) pour le
// slider, l'aperçu et la fiche ; en grand écran, seuls les trois premiers
// gestes (carte, molette) gardent un sens.
// Mode d'emploi : docs/guides/tester-la-version-web.md
import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, rmSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { servir } from './serveur.mjs';

const ici = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const i = args.indexOf('--url');
let adresse = i >= 0 ? args[i + 1] : undefined;
let serveur;
if (!adresse) {
  const servi = await servir(join(ici, '..', 'build', 'web'));
  serveur = servi.serveur;
  adresse = `http://127.0.0.1:${servi.port}/Histolyon/`;
}

// Firefox en snap ne lit un profil que sous ~/snap/firefox/common.
const racine = existsSync(join(homedir(), 'snap', 'firefox', 'common'))
  ? join(homedir(), 'snap', 'firefox', 'common')
  : tmpdir();
const port = 9400 + Math.floor(Math.random() * 500);
const profil = join(racine, `histolyon-mesure-${port}`);
mkdirSync(profil, { recursive: true });
spawn(process.env.FIREFOX ?? 'firefox', ['--headless', '--no-remote', '--profile', profil, '--remote-debugging-port', String(port), 'about:blank'], {
  stdio: 'ignore',
});
await new Promise((r) => setTimeout(r, 8000));

const ws = new WebSocket(`ws://127.0.0.1:${port}/session`);
await new Promise((r, e) => {
  ws.onopen = r;
  ws.onerror = () => e(new Error('Firefox ne répond pas en WebDriver BiDi'));
});
let n = 0;
const attente = new Map();
ws.onmessage = (m) => {
  const d = JSON.parse(m.data);
  if (d.id && attente.has(d.id)) {
    attente.get(d.id)(d);
    attente.delete(d.id);
  }
};
const bidi = (method, params) =>
  new Promise((r) => {
    const id = ++n;
    attente.set(id, r);
    ws.send(JSON.stringify({ id, method, params }));
  });

// Firefox doit toujours être refermé, sinon il reste en arrière-plan.
const fermer = async (code) => {
  try {
    await Promise.race([bidi('browser.close', {}), new Promise((r) => setTimeout(r, 5000))]);
  } catch {}
  // Firefox écrit encore dans son profil en se fermant.
  await new Promise((r) => setTimeout(r, 3000));
  rmSync(profil, { recursive: true, force: true, maxRetries: 3, retryDelay: 1000 });
  serveur?.close();
  process.exit(code);
};
process.on('uncaughtException', (e) => {
  console.log('erreur :', e.message);
  fermer(1);
});
setTimeout(() => {
  console.log('délai dépassé');
  fermer(1);
}, 180000).unref();

await bidi('session.new', { capabilities: {} });
const context = (await bidi('browsingContext.getTree', {})).result.contexts[0].context;
await bidi('browsingContext.setViewport', {
  context,
  viewport: { width: Number(process.env.L ?? 430), height: Number(process.env.H ?? 900) },
  devicePixelRatio: Number(process.env.DPR ?? 1),
});
await bidi('browsingContext.navigate', { context, url: adresse, wait: 'complete' });
await new Promise((r) => setTimeout(r, Number(process.env.CHARGEMENT_MS ?? 25000)));

const evaluer = async (expr) =>
  (await bidi('script.evaluate', { expression: expr, target: { context }, awaitPromise: true, resultOwnership: 'none' })).result
    ?.result?.value;
console.log(`${adresse} — densité de rendu ${await evaluer('String(window.devicePixelRatio)')}`);

const pause = (ms) => new Promise((r) => setTimeout(r, ms));
const souris = (actions) =>
  bidi('input.performActions', { context, actions: [{ type: 'pointer', id: 'souris', parameters: { pointerType: 'mouse' }, actions }] });
const glisser = async ([a, b], attente = 300) => {
  const actions = [{ type: 'pointerMove', x: a[0], y: a[1] }, { type: 'pointerDown', button: 0 }];
  for (let k = 1; k <= 30; k++) {
    actions.push({ type: 'pointerMove', x: Math.round(a[0] + ((b[0] - a[0]) * k) / 30), y: Math.round(a[1] + ((b[1] - a[1]) * k) / 30), duration: 16 });
  }
  actions.push({ type: 'pointerUp', button: 0 }, { type: 'pause', duration: attente });
  await souris(actions);
};
const clic = (x, y, attente) =>
  souris([{ type: 'pointerMove', x, y }, { type: 'pointerDown', button: 0 }, { type: 'pointerUp', button: 0 }, { type: 'pause', duration: attente }]);
const molette = async (x, y, dy, fois) => {
  for (let k = 0; k < fois; k++) {
    await bidi('input.performActions', {
      context,
      actions: [{ type: 'wheel', id: 'molette', actions: [{ type: 'scroll', x, y, deltaX: 0, deltaY: dy, duration: 50 }] }],
    });
  }
};

const mesurer = async (nom, geste) => {
  await evaluer(
    '(() => { window.__images = []; const b = (t) => { window.__images.push(t); window.__raf = requestAnimationFrame(b); }; window.__raf = requestAnimationFrame(b); })()',
  );
  const debut = Date.now();
  await geste();
  const duree = Date.now() - debut;
  const r = JSON.parse(
    await evaluer(
      '(() => { cancelAnimationFrame(window.__raf); const t = window.__images; const e = t.slice(1).map((v, i) => v - t[i]).sort((a, b) => a - b); return JSON.stringify({ images: t.length, p95: e[Math.floor(e.length * 0.95)] }); })()',
    ),
  );
  console.log(`${nom.padEnd(22)} ${((r.images * 1000) / duree).toFixed(1).padStart(5)} img/s   95e centile ${String(Math.round(r.p95)).padStart(3)} ms`);
};

await mesurer('repos', () => pause(2000));
await mesurer('glisser la carte', async () => {
  for (const geste of [[[215, 300], [215, 550]], [[215, 550], [215, 300]], [[100, 400], [330, 400]], [[330, 400], [100, 400]]]) {
    await glisser(geste);
  }
});
await mesurer('zoomer à la molette', async () => {
  await molette(215, 400, -120, 6);
  await molette(215, 400, 120, 6);
  await pause(500);
});
await mesurer('glisser le slider', async () => {
  await glisser([[373, 743], [250, 743]]);
  await glisser([[250, 743], [373, 743]], 800);
});
await mesurer('ouvrir un aperçu', () => clic(272, 186, 1500));
await mesurer('déplier en fiche', () => clic(215, 800, 2500));
await mesurer('défiler la fiche', async () => {
  await molette(215, 500, 200, 10);
  await pause(500);
});
await fermer(0);
