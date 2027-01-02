/* koksha-extension
{
  "api": 1,
  "id": "obs",
  "icon": "🖍️",
  "version": "1.0.0",
  "name": "Koksha->OBS",
  "description": {"en": "Drawings of viewers in your OBS stream", "ru": "Рисунки зрителей в вашей трансляции OBS", "es": "Los dibujos de los espectadores en tu emisión de OBS", "pt": "Os desenhos dos espectadores na sua transmissão do OBS", "de": "Zeichnungen der Zuschauer in deinem OBS-Stream", "fr": "Les dessins des spectateurs dans votre diffusion OBS", "zh": "在您的 OBS 直播中显示观众的涂鸦", "ja": "視聴者の描き込みを OBS の配信に表示します", "tr": "İzleyicilerin çizimleri OBS yayınınızda", "uk": "Малюнки глядачів у вашій трансляції OBS"},
  "permissions": ["drawings.local"]
}
*/

// The app itself serves the drawings (`rust/src/page`) and shows the link on the page of this
// extension, while it is on: the link is a secret, and extensions are never given it.
koksha.app(() => {});
