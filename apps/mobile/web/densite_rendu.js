// Densité de rendu dans Firefox (DEC-122, #233).
//
// Flutter (CanvasKit) et la carte (maplibre-gl) dessinent chaque image à la
// densité de l'écran : sur un écran de densité 2, quatre fois plus de pixels
// qu'en densité 1. Mesuré le 18/12/2026 dans Firefox 162 (fenêtre de
// 1600 × 900, densité 2) : 47 images par seconde en glissant la carte,
// 43 en faisant défiler une fiche. Plafonnée à 1,5, la même page tient
// 58 à 60 et 51, pour une netteté à peine moins fine. Chrome tient 60 images
// par seconde à pleine densité : il n'est pas touché.
//
// Chargé avant Flutter et maplibre-gl, qui lisent tous deux
// `window.devicePixelRatio`.
(() => {
  const PLAFOND = 1.5;
  if (!/firefox/i.test(navigator.userAgent)) return;
  const descripteur = Object.getOwnPropertyDescriptor(Window.prototype, 'devicePixelRatio')
    ?? Object.getOwnPropertyDescriptor(window, 'devicePixelRatio');
  const lire = descripteur?.get ? () => descripteur.get.call(window) : () => 1;
  Object.defineProperty(window, 'devicePixelRatio', {
    configurable: true,
    get: () => Math.min(lire(), PLAFOND),
  });
})();
