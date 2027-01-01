/* koksha-extension
{
  "api": 1,
  "id": "microphone",
  "icon": "🎚️",
  "version": "1.1.0",
  "name": {"en": "Advanced microphone settings", "ru": "Расширенные настройки микрофона", "es": "Ajustes avanzados del micrófono", "pt": "Definições avançadas do microfone", "de": "Erweiterte Mikrofoneinstellungen", "fr": "Réglages avancés du micro", "zh": "麦克风高级设置", "ja": "マイクの詳細設定", "tr": "Gelişmiş mikrofon ayarları", "uk": "Розширені налаштування мікрофона"},
  "description": {"en": "Equalizer, gate, compressor and other modules, presets and calibration. For those who tune the sound themselves.", "ru": "Эквалайзер, гейт, компрессор и другие модули, пресеты и калибровка. Для тех, кто настраивает звук сам.", "es": "Ecualizador, puerta de ruido, compresor y otros módulos, preajustes y calibración. Para quien ajusta el sonido por su cuenta.", "pt": "Equalizador, noise gate, compressor e outros módulos, predefinições e calibração. Para quem ajusta o som por si.", "de": "Equalizer, Gate, Kompressor und weitere Module, Presets und Kalibrierung. Für alle, die den Klang selbst einstellen.", "fr": "Égaliseur, gate, compresseur et autres modules, préréglages et calibrage. Pour ceux qui règlent le son eux-mêmes.", "zh": "均衡器、噪声门、压缩器等模块，以及预设和校准。适合想自己调音的人。", "ja": "イコライザー、ゲート、コンプレッサーなどのモジュール、プリセットとキャリブレーション。音を自分で調整したい人向けです。", "tr": "Ekolayzer, gate, kompresör ve diğer modüller, ön ayarlar ve kalibrasyon. Sesi kendisi ayarlayanlar için.", "uk": "Еквалайзер, гейт, компресор та інші модулі, пресети й калібрування. Для тих, хто налаштовує звук сам."},
  "permissions": []
}
*/

// The app itself draws the settings of this extension (`VoiceRack`) and works by them while it is on:
// the modules show the live sound, which extensions are never given.
koksha.app(() => {});
