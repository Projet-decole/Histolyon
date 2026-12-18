// Sert la version web construite sous /Histolyon/, comme GitHub Pages.
//
// Gère les requêtes Range (PMTiles lit la carte par morceaux). Avec
// `commePages: true`, imite aussi GitHub Pages : un client qui accepte gzip
// reçoit le fichier entier compressé, même s'il demandait une plage.
//
// Utilisable seul : node serveur.mjs <dossier> [port] [--comme-pages]
import { createReadStream, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createGzip } from 'node:zlib';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.css': 'text/css',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.glb': 'model/gltf-binary',
  '.pmtiles': 'application/octet-stream',
};

export function servir(dossier, { port = 0, commePages = false } = {}) {
  const serveur = createServer((req, res) => {
    const chemin = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (!chemin.startsWith('/Histolyon/')) {
      res.writeHead(302, { Location: '/Histolyon/' }).end();
      return;
    }
    let fichier = normalize(join(dossier, chemin.slice('/Histolyon/'.length)));
    if (!fichier.startsWith(normalize(dossier))) return res.writeHead(403).end();
    let infos;
    try {
      infos = statSync(fichier);
      if (infos.isDirectory()) {
        fichier = join(fichier, 'index.html');
        infos = statSync(fichier);
      }
    } catch {
      return res.writeHead(404).end();
    }
    const entetes = {
      'Content-Type': TYPES[extname(fichier)] ?? 'application/octet-stream',
      'Accept-Ranges': 'bytes',
      'Cache-Control': 'no-cache',
    };
    if (commePages && /gzip/.test(req.headers['accept-encoding'] ?? '')) {
      res.writeHead(200, { ...entetes, 'Content-Encoding': 'gzip' });
      createReadStream(fichier).pipe(createGzip()).pipe(res);
      return;
    }
    const plage = /^bytes=(\d*)-(\d*)$/.exec(req.headers.range ?? '');
    if (!plage) {
      res.writeHead(200, { ...entetes, 'Content-Length': infos.size });
      createReadStream(fichier).pipe(res);
      return;
    }
    let [debut, fin] = [plage[1], plage[2]];
    if (debut === '') {
      [debut, fin] = [Math.max(0, infos.size - Number(fin)), infos.size - 1];
    } else {
      [debut, fin] = [Number(debut), Math.min(fin ? Number(fin) : infos.size - 1, infos.size - 1)];
    }
    if (debut > fin) return res.writeHead(416).end();
    res.writeHead(206, {
      ...entetes,
      'Content-Range': `bytes ${debut}-${fin}/${infos.size}`,
      'Content-Length': fin - debut + 1,
    });
    createReadStream(fichier, { start: debut, end: fin }).pipe(res);
  });
  return new Promise((ok) =>
    serveur.listen(port, '127.0.0.1', () => ok({ serveur, port: serveur.address().port })),
  );
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const [dossier, port] = process.argv.slice(2).filter((a) => !a.startsWith('--'));
  const { port: p } = await servir(dossier, {
    port: Number(port ?? 8090),
    commePages: process.argv.includes('--comme-pages'),
  });
  console.log(`http://127.0.0.1:${p}/Histolyon/`);
}
