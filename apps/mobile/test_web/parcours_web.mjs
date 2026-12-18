// Parcours de bout en bout de la version web (#232).
//
// Rejoue dans Chromium le parcours de la première tranche : carte, slider,
// pin, aperçu, dépliement, fiche, récit, 3D, retour. Une capture par étape
// dans captures/, un résumé à la fin, code de sortie 1 si une étape échoue.
//
//   node parcours_web.mjs                 sert apps/mobile/build/web (le construit s'il manque)
//   node parcours_web.mjs --construire    reconstruit la version web d'abord
//   node parcours_web.mjs --comme-pages   sert en gzip sans Range, comme GitHub Pages
//   node parcours_web.mjs --url https://projet-decole.github.io/Histolyon/
//   node parcours_web.mjs --gpu           WebGL matériel au lieu de logiciel
//
// Mode d'emploi : docs/guides/tester-la-version-web.md
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { servir } from './serveur.mjs';

const ici = dirname(fileURLToPath(import.meta.url));
const app = join(ici, '..');
const args = process.argv.slice(2);
const option = (nom) => {
  const i = args.indexOf(nom);
  return i >= 0 ? args[i + 1] : undefined;
};
const drapeau = (nom) => args.includes(nom);

const { chromium } = await import(process.env.PLAYWRIGHT ?? 'playwright');

// Téléphone : la mise en page et les coordonnées ci-dessous supposent 430 × 900.
const LARGEUR = 430;
const HAUTEUR = 900;
const CHARGEMENT_MS = Number(process.env.CHARGEMENT_MS ?? 60000);

let adresse = option('--url');
let serveur;
if (!adresse) {
  const web = join(app, 'build', 'web');
  if (drapeau('--construire') || !existsSync(join(web, 'index.html'))) {
    console.log('Construction de la version web (quelques minutes)…');
    execFileSync('flutter', ['build', 'web', '--release', '--base-href', '/Histolyon/'], {
      cwd: app,
      stdio: 'inherit',
    });
  }
  const servi = await servir(web, { commePages: drapeau('--comme-pages') });
  serveur = servi.serveur;
  adresse = `http://127.0.0.1:${servi.port}/Histolyon/`;
}
if (!adresse.endsWith('/')) adresse += '/';

const captures = join(ici, 'captures');
rmSync(captures, { recursive: true, force: true });
mkdirSync(captures);

const navigateur = await chromium.launch({
  args: drapeau('--gpu')
    ? ['--enable-gpu', '--use-angle=vulkan', '--enable-features=Vulkan', '--ignore-gpu-blocklist']
    : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await navigateur.newPage({ viewport: { width: LARGEUR, height: HAUTEUR } });
const incidents = [];
page.on('pageerror', (e) => incidents.push(`erreur JS : ${e.message}`));
page.on('response', (r) => {
  if (r.status() >= 400) incidents.push(`HTTP ${r.status()} ${r.url()}`);
});

// --- Lecture de l'écran -------------------------------------------------
//
// Flutter dessine dans un canvas : on lit l'écran par son arbre
// d'accessibilité (flt-semantics), qu'on rend transparent aux clics pour que
// la souris atteigne les mêmes cibles qu'un vrai doigt. Les clics passent par
// des coordonnées, jamais par l'arbre : c'est ce qui révèle les défauts de
// superposition (carte HTML sous le canvas Flutter).

async function activerAccessibilite() {
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.addStyleTag({
    content:
      'flt-semantics, flt-semantics-container, flt-semantics-host, flt-semantics-placeholder { pointer-events: none !important; }',
  });
}

/** Éléments accessibles : libellé, rôle et centre à l'écran. */
const elements = () =>
  page.evaluate(() =>
    [...document.querySelectorAll('flt-semantics')]
      .map((e) => {
        const r = e.getBoundingClientRect();
        // Libellé : aria-label, ou le texte propre du nœud (pas celui de ses enfants).
        const propre = [...e.childNodes]
          .filter((c) => c.nodeType === Node.TEXT_NODE || c.tagName === 'SPAN')
          .map((c) => c.textContent)
          .join('');
        const libelle = (e.getAttribute('aria-label') || propre).trim();
        return { libelle, role: e.getAttribute('role'), x: r.x + r.width / 2, y: r.y + r.height / 2, h: r.height };
      })
      .filter((e) => e.libelle),
  );

async function trouver(motif, { role, delai = 10000 } = {}) {
  const fin = Date.now() + delai;
  for (;;) {
    // Le plus petit élément qui correspond : un conteneur fusionné reprend
    // les libellés de ses enfants.
    const e = (await elements())
      .filter((e) => motif.test(e.libelle) && (!role || e.role === role))
      .sort((a, b) => a.h - b.h)[0];
    if (e) return e;
    if (Date.now() > fin) return null;
    await page.waitForTimeout(250);
  }
}

async function exiger(motif, options) {
  const e = await trouver(motif, options);
  if (!e) {
    const vus = (await elements()).map((e) => e.libelle.split('\n')[0].slice(0, 30));
    throw new Error(`introuvable à l'écran : ${motif} (vus : ${[...new Set(vus)].join(' | ')})`);
  }
  return e;
}

async function absent(motif, delai = 3000) {
  const fin = Date.now() + delai;
  while (Date.now() < fin) {
    if (!(await elements()).some((e) => motif.test(e.libelle))) return true;
    await page.waitForTimeout(250);
  }
  return false;
}

async function glisser([x1, y1], [x2, y2], pas = 15) {
  await page.mouse.move(x1, y1);
  await page.mouse.down();
  for (let i = 1; i <= pas; i++) {
    await page.mouse.move(x1 + ((x2 - x1) * i) / pas, y1 + ((y2 - y1) * i) / pas);
    await page.waitForTimeout(20);
  }
  await page.mouse.up();
}

/** Part des pixels qui diffèrent nettement entre deux captures de même taille. */
async function ecart(avant, apres) {
  return page.evaluate(
    async ([a, b]) => {
      const lire = async (b64) => {
        const image = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob());
        const c = new OffscreenCanvas(image.width, image.height).getContext('2d');
        c.drawImage(image, 0, 0);
        return c.getImageData(0, 0, image.width, image.height).data;
      };
      const [p, q] = [await lire(a), await lire(b)];
      let differents = 0;
      for (let i = 0; i < p.length; i += 4) {
        if (Math.abs(p[i] - q[i]) + Math.abs(p[i + 1] - q[i + 1]) + Math.abs(p[i + 2] - q[i + 2]) > 60) differents++;
      }
      return differents / (p.length / 4);
    },
    [avant.toString('base64'), apres.toString('base64')],
  );
}

const zoneCarte = { x: 0, y: 0, width: LARGEUR, height: 620 };
const scene = () =>
  page.evaluate(() => {
    const m = document.querySelector('model-viewer');
    if (!m) return null;
    const r = m.getBoundingClientRect();
    return {
      src: m.getAttribute('src'),
      charge: m.loaded === true,
      angle: m.getCameraOrbit?.().theta ?? null,
      x: r.x + r.width / 2,
      y: r.y + r.height / 2,
      largeur: r.width,
      droite: r.right,
      bas: r.bottom,
    };
  });

// --- Le parcours ----------------------------------------------------------

const etapes = [
  [
    'la carte s’affiche avec ses pins et le slider',
    async () => {
      await page.goto(adresse);
      await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: CHARGEMENT_MS });
      await activerAccessibilite();
      await exiger(/Le palais de la Bourse/, { role: 'button', delai: CHARGEMENT_MS });
      await exiger(/Fin de la plage/, { delai: CHARGEMENT_MS });
      await page.waitForTimeout(3000); // les tuiles finissent d'arriver
    },
  ],
  [
    'glisser le slider ne déplace pas la carte',
    async () => {
      const fin = await exiger(/Fin de la plage/);
      const avant = await page.screenshot({ clip: zoneCarte });
      await glisser([fin.x, fin.y], [fin.x - 130, fin.y]);
      await page.waitForTimeout(500);
      await glisser([fin.x - 130, fin.y], [fin.x, fin.y]);
      await page.waitForTimeout(1500);
      const part = await ecart(avant, await page.screenshot({ clip: zoneCarte }));
      if (part > 0.05) throw new Error(`la carte a bougé : ${(part * 100).toFixed(0)} % des pixels ont changé`);
    },
  ],
  [
    'toucher un pin ouvre son aperçu',
    async () => {
      const pin = await exiger(/Le palais de la Bourse/, { role: 'button' });
      await page.mouse.click(pin.x, pin.y);
      await exiger(/Aperçu : Le palais de la Bourse/);
      await exiger(/^Voir le récit$/, { role: 'button' });
    },
  ],
  [
    'toucher l’aperçu ne le ferme pas',
    async () => {
      const apercu = await exiger(/Aperçu : Le palais de la Bourse/);
      const bouton = await exiger(/^Voir le récit$/);
      // Le texte de l'aperçu, entre son haut et le bouton.
      await page.mouse.click(LARGEUR / 2, (apercu.y + bouton.y) / 2);
      await page.waitForTimeout(1500);
      if (!(await trouver(/^Voir le récit$/, { delai: 500 }))) throw new Error('l’aperçu s’est fermé');
    },
  ],
  [
    '« Voir le récit » déplie l’aperçu en fiche',
    async () => {
      const bouton = await exiger(/^Voir le récit$/);
      await page.mouse.click(bouton.x, bouton.y);
      await exiger(/^Retour$/, { role: 'button' });
      if (!(await absent(/Aperçu : /))) throw new Error('l’aperçu est encore là');
    },
  ],
  [
    'la flèche affiche tout le récit',
    async () => {
      const fleche = await exiger(/Afficher tout le récit/, { role: 'button' });
      await page.mouse.click(fleche.x, fleche.y);
      if (!(await absent(/Afficher tout le récit/))) throw new Error('la flèche est restée');
    },
  ],
  [
    'le retour ramène à la carte',
    async () => {
      const retour = await exiger(/^Retour$/, { role: 'button' });
      await page.mouse.click(retour.x, retour.y);
      await exiger(/Le palais de la Bourse/, { role: 'button' });
    },
  ],
  [
    'la vignette 3D se charge',
    async () => {
      // Nouvelle page : un simple changement d'ancre ne recharge pas l'app.
      await page.goto('about:blank');
      await page.goto(`${adresse}#/pin/fontaine-des-jacobins`);
      await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: CHARGEMENT_MS });
      await activerAccessibilite();
      await exiger(/^Retour$/, { role: 'button', delai: CHARGEMENT_MS });
      // La vignette est plus bas dans la fiche : on défile jusqu'à l'amener
      // au milieu de l'écran (la scène n'existe qu'une fois visible).
      await page.mouse.move(LARGEUR / 2, HAUTEUR / 2);
      for (let i = 0; i < 12; i++) {
        const v = await scene();
        if (v && Math.abs(v.y - HAUTEUR / 2) < 120) break;
        await page.mouse.wheel(0, v ? v.y - HAUTEUR / 2 : 300);
        await page.waitForTimeout(700);
      }
      const fin = Date.now() + 30000;
      let s = await scene();
      while (!s?.charge && Date.now() < fin) {
        await page.waitForTimeout(500);
        s = await scene();
      }
      if (!s) throw new Error('aucune scène 3D dans la page');
      if (!s.charge) throw new Error(`le modèle ne se charge pas (${s.src})`);
      if (!(await absent(/Chargement/i, 5000))) throw new Error('le libellé de chargement reste affiché');
    },
  ],
  [
    'glisser sur la vignette fait tourner le modèle',
    async () => {
      const s = await scene();
      await glisser([s.x - s.largeur / 4, s.y], [s.x + s.largeur / 4, s.y]);
      await page.waitForTimeout(300);
      const apres = await scene();
      if (Math.abs(apres.angle - s.angle) < 0.05) throw new Error('le modèle n’a pas tourné');
    },
  ],
  [
    '« Voir en 3D » ouvre le plein écran, « Fermer » revient à la fiche',
    async () => {
      // Le bouton n'a pas de nœud d'accessibilité à lui (il est fusionné
      // dans le récit) : on le vise dans le coin bas droit de la vignette.
      const v = await scene();
      await page.mouse.click(v.droite - 32, v.bas - 32);
      const fermer = await exiger(/^Fermer la vue 3D$/, { role: 'button' });
      const s = await scene();
      if (!s || s.largeur < LARGEUR * 0.9) throw new Error('la scène n’occupe pas l’écran');
      await page.mouse.click(fermer.x, fermer.y);
      if (!(await absent(/^Fermer la vue 3D$/))) throw new Error('« Fermer » n’a pas refermé le plein écran');
      const retour = await scene();
      if (!retour || retour.largeur > LARGEUR * 0.95) throw new Error('la vignette n’est pas revenue');
    },
  ],
];

const resultats = [];
let n = 0;
for (const [nom, faire] of etapes) {
  n++;
  const debut = Date.now();
  try {
    await faire();
    resultats.push({ nom, ok: true });
  } catch (e) {
    resultats.push({ nom, ok: false, raison: e.message.split('\n')[0] });
  }
  const r = resultats.at(-1);
  await page.screenshot({ path: join(captures, `${String(n).padStart(2, '0')}-${r.ok ? 'ok' : 'echec'}.png`) });
  console.log(`${r.ok ? '✓' : '✗'} ${String(n).padStart(2)} ${nom} (${((Date.now() - debut) / 1000).toFixed(1)} s)${r.ok ? '' : `\n     → ${r.raison}`}`);
}

await navigateur.close();
serveur?.close();

const echecs = resultats.filter((r) => !r.ok).length;
if (incidents.length) console.log(`\nIncidents relevés :\n  ${[...new Set(incidents)].join('\n  ')}`);
console.log(`\n${resultats.length - echecs}/${resultats.length} étapes réussies sur ${adresse} — captures dans ${captures}`);
process.exit(echecs ? 1 : 0);
