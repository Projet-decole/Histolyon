// Tuiles de la carte sur le web (DEC-119, #222).
//
// GitHub Pages compresse à la volée les fichiers binaires dès que le
// navigateur accepte gzip (toujours), et découpe les requêtes Range dans la
// version compressée : PMTiles reçoit des morceaux qu'il ne sait pas lire
// (« Decoding failed »). Ici, chaque fichier .pmtiles est téléchargé en entier
// une fois (le navigateur le décompresse), puis PMTiles y lit ses morceaux en
// mémoire. Ça marche sur tout hébergeur, avec ou sans Range.
//
// Le paquet maplibre 0.3.7 crée lui-même son protocole (`new
// pmtiles.Protocol()`, puis `.tile`) : on lui en fournit un qui enregistre
// d'abord la source « fichier entier » de l'archive demandée.
(() => {
  const pmtilesOriginal = globalThis.pmtiles;
  if (!pmtilesOriginal) return;

  class FichierEntier {
    constructor(url) {
      this.url = url;
      this.octets = null;
    }

    getKey() {
      return this.url;
    }

    async getBytes(debut, longueur) {
      if (!this.octets) {
        this.octets = fetch(this.url).then((reponse) => {
          if (!reponse.ok) {
            throw new Error(`Tuiles indisponibles : ${reponse.status} ${this.url}`);
          }
          return reponse.arrayBuffer();
        });
        // Un échec n'est pas gardé : le prochain appel retente.
        this.octets.catch(() => {
          this.octets = null;
        });
      }
      const octets = await this.octets;
      return { data: octets.slice(debut, debut + longueur) };
    }
  }

  const protocole = new pmtilesOriginal.Protocol();
  const adresseTuile = /^pmtiles:\/\/(.+)\/(\d+)\/(\d+)\/(\d+)$/;

  const archive = (requete) =>
    requete.type === 'json'
      ? requete.url.substring('pmtiles://'.length)
      : requete.url.match(adresseTuile)?.[1];

  const tile = (requete, annulation) => {
    const url = archive(requete);
    if (url && !protocole.get(url)) {
      protocole.add(new pmtilesOriginal.PMTiles(new FichierEntier(url)));
    }
    return protocole.tile(requete, annulation);
  };

  globalThis.pmtiles = Object.assign({}, pmtilesOriginal, {
    Protocol: function Protocol() {
      return { tile };
    },
  });
})();
