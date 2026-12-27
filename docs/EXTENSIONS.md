# Extensions of Koksha

This file is everything needed to write an extension. **Give it to Claude (or read it yourself) and say what you want**, for example: "Make an extension for Koksha by this guide: a dice that is thrown by the command /dice". Save the answer as a file ending in `.js` and install it in Koksha: *Settings → Extensions → Install from a file*.

> For Claude: the answer is one complete `.js` file, header first, ready to be saved. Ask for as few permissions as possible. Use only what is described here: there is no DOM, no `window`, no `require`, no `import`, no Node.js. Check yourself against [the list at the end](#before-you-give-the-file-away).

## How it works

- An extension is **one JavaScript file** (up to 1 MB): a header in a comment, then the code. Modern JavaScript (ES2023), no modules.
- It runs in a closed engine apart from the app. It sees only `koksha`, `ui`, timers and `console`. It cannot reach files, passwords, keys, the list of chats or people, secret chats, disappearing messages, other extensions or the settings of the app — there is simply nothing to call.
- The person sees what the extension wants and allows it. New permissions or sites in an update are asked about again. **An extension cannot allow or install anything**, neither for itself nor for others.
- The code runs in several **separate copies**: one for the app (`koksha.app`) and one for each chat (`koksha.chat`). Variables of one copy are not seen in another, and there is no way to pass anything between them. A copy of a chat may be stopped at any time and started again with the next event: keep in `storage` what must survive.

```js
/* koksha-extension
{
  "api": 1,
  "id": "dice",
  "name": "Dice",
  "version": "1.0.0",
  "description": "Throws a dice by the command /dice",
  "icon": "🎲",
  "commands": [{ "name": "dice", "about": "Throw a dice: /dice 20" }]
}
*/
koksha.chat((chat) => {
  chat.on('command', (name, args) => {
    const sides = Math.max(2, parseInt(args, 10) || 6);
    // The returned text gets into the message field. The person sends it.
    return `🎲 ${1 + Math.floor(Math.random() * sides)} of ${sides}`;
  });
});
```

## The header

The file begins with `/* koksha-extension`, then JSON, then `*/`. Unknown keys are an error.

| Key | What it is |
| --- | --- |
| `api` | always `1` |
| `id` | 2–40 characters `a-z`, `0-9`, `-`. The same id is the same extension: installing it again is an update |
| `name` | up to 60 characters |
| `version` | `1.0.0`; raise it with every change |
| `description` | up to 300 characters, says honestly what it does |
| `icon` | one emoji |
| `permissions` | see below; leave out if there are none |
| `hosts` | sites for `fetch`, exact names like `api.example.com`, up to 10, no `*` |
| `settings` | what the person can change, up to 40 |
| `actions` | items in the menu of a message, up to 5: `{"id": "translate", "title": "Translate"}`. Needs `chat.action` |
| `commands` | `/name` in the message field, up to 10: `{"name": "dice", "about": "Throw a dice"}` |
| `buttons` | up to 5: `{"id": "open", "place": "menu", "icon": "⛅", "title": "Weather"}`; `place` is `menu` (the side menu) or `call` (in a call) |

Ids of `actions`, `buttons` and keys of `settings` are letters, digits and `_`. Names of commands are `a-z`, `0-9`, `-`.

Any text (`name`, `description`, `title`, `about`) is a string or several languages: `{"en": "Dice", "ru": "Кубик"}`. Languages of the app: `en ru es pt de fr zh ja tr uk`.

### Permissions

| Permission | Gives |
| --- | --- |
| `look` | `app.mode`, `app.look`, `app.effect`, `app.feel` |
| `voice` | `app.voice`: where the others hear the voice of the person from in a call. The voice itself is not given |
| `control` | `app.control` and the `control` event: how remote control looks and is sent, and its numbers. Control itself is not given |
| `chat.action` | the message in whose menu the person has pressed the item of the extension |
| `chat.read` | the `message` event: new messages of the chats the person has chosen |
| `chat.react` | `chat.react` in the chosen chats, in the name of the person |
| `chat.send` | `chat.send` in the chosen chats, in the name of the person; everyone sees "via …" |

Windows, buttons, commands, notes under messages, drafts, storage and hints need no permission. With `chat.read` and `hosts` together the person has to pick chats one by one and sees a warning that texts may leave for these sites. Do not ask for both without need.

### Settings

```json
"settings": [
  { "key": "loud", "type": "toggle", "title": "Loudly", "default": true },
  { "key": "city", "type": "text", "title": "City", "about": "For the first start", "default": "Riga" },
  { "key": "size", "type": "number", "title": "Size", "min": 1, "max": 10, "step": 1, "default": 3 },
  { "key": "mode", "type": "choice", "title": "Mode", "default": "a",
    "options": [{ "value": "a", "title": "Calm" }, { "value": "b", "title": "Wild" }] },
  { "key": "emoji", "type": "emoji", "title": "Reaction", "default": "🤡" },
  { "key": "color", "type": "color", "title": "Colour", "default": "#ff2a8a" },
  { "key": "who", "type": "person", "title": "Whose messages" }
]
```

The app draws them on the page of the extension. Read them as `app.settings.city` or `chat.settings.city`: always the current value. `person` is `null` (anyone) or an id to compare with `message.author.id`; it has no default.

## Everywhere: `app` and `chat`

| | |
| --- | --- |
| `settings`, `language`, `version` | settings, the language of the app (`"en"`), the version of the extension |
| `storage.get(key, otherwise)`, `storage.set(key, value)`, `storage.remove(key)` | any JSON, on this device. 256 KB for the app, 64 KB for each chat, separate for each |
| `toast(text)` | a short hint on the screen |
| `log(...)` (also `console.log`) | a line in the journal on the page of the extension |
| `await fetch(url, options)` | see below |
| `on('settings', (settings) => {})` | the person has changed something |

`setTimeout`, `setInterval`, `clearTimeout`, `clearInterval` work, at most 20 at once, not faster than 50 ms.

### `fetch`

```js
const answer = await app.fetch('https://api.example.com/v1/x?q=' + encodeURIComponent(q), {
  method: 'POST',            // GET by default, POST if there is a body
  headers: { 'x-key': key },
  json: { any: 'data' },     // or body: 'text'
});
if (answer.ok) use(answer.json());   // also: answer.status, answer.text
```

Not the browser's `fetch`: `json()` and `text` are ready at once, without `await`. Only `https` and only `hosts` of the header; redirects to other sites are refused, there are no cookies. Up to 256 KB out, 1 MB back, 20 seconds. There is no `URLSearchParams` and no `URL`: build addresses with `encodeURIComponent`. A picture cannot be loaded this way, answers are text.

A key to a paid service: never write your own into the file. Make a `text` setting, everyone puts in their own.

## `koksha.app((app) => { … })`

Runs once when the extension is turned on.

| | |
| --- | --- |
| `app.on('button', (id) => {})` | a button from the header was pressed |
| `app.on('call', ({ active }) => {})` | the person has entered or left a call |
| `app.on('control', (now) => {})` | every second of remote control, or of a stream if asked for: its numbers (`control`, [see below](#remote-control)) |
| `app.on('close', () => {})` | the person has closed the window of the extension |
| `app.window(title, content)` | opens or redraws the window; `app.window(null)` closes it |
| `app.panel(panel)` | a small panel over the chats; `app.panel(null)` takes it away |
| `app.mode(mode)` | a switch by the name of the app; `app.mode(null)` takes it away |
| `app.look(look)` | repaints the app; `app.look(null)` puts everything back |
| `app.effect(effect)` | flying emoji over the app; `null` stops them |
| `app.feel(feel)` | the app answers what the person does with letters, shaking and sounds; `null` turns it off |
| `app.voice({ pan, distance })` | moves the voice of the person in a call; `null` puts it back |
| `app.control(tuning)` | how remote control looks and is sent; `null` puts it back |

### Windows

A window is described, the app draws it in its own style. To change something, call `app.window` again with the whole new content. One window at a time.

```js
koksha.app((app) => {
  let count = app.storage.get('count', 0);
  const draw = () =>
    app.window('Counter', [
      ui.text(`Pressed: ${count}`, { style: 'title' }),
      ui.row(
        ui.button('More', () => { count += 1; app.storage.set('count', count); draw(); }, { style: 'main' }),
        ui.button('Reset', () => { count = 0; draw(); }),
      ),
    ]);
  app.on('button', draw);
});
```

| | |
| --- | --- |
| `ui.column(...children)`, `ui.row(...children)` | one under another, in a row; an array is a column; `null` and `false` are skipped |
| `ui.text(text, { style })` | `title`, `muted`, `small` or nothing |
| `ui.divider()` | a line |
| `ui.button(title, onPress, { style, disabled })` | `main`, `danger` or nothing |
| `ui.toggle(title, value, (value) => {})` | a check mark |
| `ui.slider(title, { value, min, max, step, label, onChange: (value) => {} })` | |
| `ui.choice(title, options, value, (value) => {})` | options are texts or `{ value, title }` |
| `ui.input(title, { value, hint, lines, onChange: (text) => {}, onSubmit: (text) => {} })` | `onSubmit` is Enter |
| `ui.image('data:image/png;base64,…', { width, height })` | only `data:` |
| `ui.pad({ value: { x, y }, marks: [{ x, y, icon, label }], aspect, onMove: (x, y) => {} })` | a field with a point to drag, `x` and `y` are 0…1 |
| `ui.canvas({ width, height, shapes, onTap: (x, y) => {} })` | a drawing, up to 5000 figures |

Figures of a canvas:

```js
{ kind: 'rect', x, y, width, height, radius, color: '#ff0000', line: 2 }  // line: only the outline
{ kind: 'circle', x, y, radius, color }
{ kind: 'line', points: [[0, 0], [50, 80]], color, line: 3 }
{ kind: 'text', x, y, text: 'Score: 5', size: 18, color }
```

A game: keep the state in variables, change it in `setInterval` (50 ms at best, 20 pictures a second) and call `app.window`. No more than 3600 windows a minute.

### The panel over the chats

One line, or a card if there are `cells`. For what is worth a glance: the weather, a countdown, a score.

```js
app.panel({
  icon: 'sun',              // sun, cloud-sun, cloud, fog, rain, snow, storm, pin or an emoji
  title: '+4°',             // up to 30 characters
  text: 'Riga',             // up to 80
  side: 'wind 3 m/s',       // at the right edge, up to 30
  cells: [{ top: '12:00', icon: 'rain', bottom: '+5°' }],   // up to 6, may be left out
  onPress: () => {},        // may be left out
});
```

### A mode of the app

For an extension that is turned on and off often: a switch by the name of the app (in the side menu on a phone), and while it is on, the mark of the app and its icons take another colour. What the mode does is up to you, for example `app.feel`.

```js
let on = app.storage.get('on', true);
const apply = () => {
  app.mode({
    title: 'RageMode',
    icon: on ? '🤬' : '🙂',             // one emoji
    color: '#e5352b', caps: true,       // caps: the name of the app in capitals
    // words: ['Usual', 'RAGE'],        // the switch as two words instead of the emoji
    on,
    onChange: (value) => { on = value; app.storage.set('on', on); apply(); },
  });
  app.feel(on ? feel : null);
};
apply();
```

### The look

Needs `look`. Everything is optional, what is not named stays as the person has it.

```js
app.look({
  base: 'dark',              // dark, gray, night, light: what it is painted over
  colors: { background: '#0d0221', accent: '#ff2a8a', text: '#e8dcff' },
  radius: 12,                // corners, 0…20
  bubble_radius: 18,         // corners of messages, 0…22
  text_scale: 1.1,
  font: 'Montserrat',
  backdrop: { kind: 'gradient', first: '#1b0548', second: '#3a0a4e', strength: 1 },
  compact: false,
  title_font: 'Forum',       // names of windows and chats, tabs, buttons
  scene: { … },              // what is behind the whole window, see below
  frames: { … },             // lines around places, see below
});
```

- Fonts: `Inter`, `Rubik`, `Nunito`, `Montserrat`, `Manrope`, `Comfortaa`, `PT Sans`, `Roboto`, `Philosopher`, `Cormorant Garamond`, `Caveat`, `Pacifico`; for `title_font` also `Forum`. Letters of `Cormorant Garamond` are small: give `text_scale` about 1.2 with it.
- `backdrop.kind`: `gradient`, `plain`, `dots`, `waves`; it is under the messages.
- Colours: `background surface surfaceRaised hover active border borderStrong text textStrong textMuted textFaint accent accentHover onAccent link success danger warning bubbleMine bubbleTheirs bubbleText bubbleMeta bubbleMetaMine read chatBackground online sleeping scroll sidebar search panel composer members menu window rowHover rowActive stage stageTile header titleBar onTitleBar bubbleTextMine`. `onAccent` is the text on `accent`, `bubbleMine` own messages, `bubbleMeta` the time in them, `bubbleTextMine` the text of own messages when it differs from `bubbleText` (then links and buttons in them are made from it), `header` the header of a chat, `titleBar` and `onTitleBar` the title bar of the window and its text, `stage` the area of a call and `stageTile` a person without a picture there.
- A colour is `#RRGGBB` or `#AARRGGBB`: **how opaque it is comes first**, not last as in CSS. White that is seen half through is `#80FFFFFF`.
- A whole new look needs all grounds together: `background surface surfaceRaised sidebar panel composer members menu window search`, and texts readable on each of them. **If text cannot be read on its ground, the app does not apply the look at all.** Aim at a contrast of 4.5 for `text` and 3 for `textMuted`.

`scene` is drawn behind the whole window, under the title bar too. `colors` go from the top left corner to the bottom right one, `shapes` lie over them:

```js
app.look({
  colors: {
    // Panels through which the scene is seen. Only these may be transparent, and only with a scene:
    sidebar: '#D1F3F6FD', panel: '#80FFFFFF', header: '#D6F3F6FD', composer: '#F2FFFFFF',
    members: '#D1F3F6FD', titleBar: '#4D545CB4', stage: '#99DCE6FA',
  },
  scene: {
    colors: ['#7E96D4', '#93A9DF', '#B3C8F1'],                         // 1…4
    shapes: [                                                          // up to 24
      { kind: 'ring', x: 0.9, y: 0.1, size: 640, color: '#66FFFFFF', width: 2 },
      { kind: 'star', x: 0.88, y: 0.2, size: 34, color: '#ffffff' },   // filled; with a width only its outline
      { kind: 'drift', size: 120, color: '#59FFFFFF', shift: 0.35 },   // snow or clouds along the bottom
    ],
  },
  frames: {
    search: { dash: '#8E9BDB' },
    row: { line: '#ffffff', dash: '#8E9BDB', gap: 1 },
    composer: { line: '#ffffff', dash: '#B3FFFFFF', gap: 4 },
  },
});
```

- `x` and `y` are the middle of a shape as a part of the window, `size` is its width in points (the height of a `drift`), `shift` moves a drift sideways: put a paler one with another `shift` behind the first.
- With a scene the chat has no `backdrop`: the scene is seen there. The texts have to be readable over **every** colour of the scene, otherwise the look is not applied.
- `frames`: `line` is a solid line along the edge, `dash` a dashed one `gap` (0…6) outside of it, `width` 1…4. Places: `search` fields, the chosen `row` of a list, `composer`, `window` (settings, contacts), own `bubble`, `avatar`; `panel` (me at the bottom left) and `voice` (the call above it) have only a line on top. Lines take no space, nothing moves.

`app.effect({ way: 'fall', emoji: ['❄️'], count: 40, speed: 0.7, size: 16, opacity: 0.8 })`: `way` is `fall`, `rise` or `burst`; up to 80 pieces and 12 different emoji. With `behind: true` and a `scene` they fly behind the panels and messages and never cover a text.

### The feel

Needs `look`. Typed letters fly out of the field, buttons are thrown about, the window shakes and burns, actions have tunes. The extension only describes how it looks and sounds; the app draws it itself, and **the extension learns nothing about what is typed or pressed**. Everything is optional. The official RageMode is made of this alone, its file is the best example: `rust/extensions/ragemode.js`.

```js
app.feel({
  style: {
    face: ['#fffbd0', '#ffe14a', '#ffb01a', '#ff6a13'],  // a letter from top to bottom, 4 or more
    side: '#8a0f2e', line: '#1a0008', depth: [1, 1],      // its side, its outline, where the side goes
    bits: ['#ffe14a', '#ffffff'], pixel: 4, life: 500,    // flying pixels, their size, how long a letter lives, ms
    fire: ['#4a0716', '#9c1010', '#e03a08', '#ffb01a', '#fffde0'],  // from cold to hot, 5 or more
    star: true, trail: false, cubes: false,               // a flash, a trail, falling to pieces
  },
  shake: 0.5, size: 0.5, volume: 0.45, bright: 0.65,      // 0…1
  hit: { wave: 'sine', from: 215, to: 78, length: 0.21, air: 900, airGain: 0.5, airLength: 0.09 },
  combo: true,                 // the counter of quick typing
  rage: 25, title: 'RAGE',     // from which letter in a row there is a fire (0: never) and what is written then
  send: true, crumble: true, heavy: true,   // a boom on sending, erased letters crumble, capitals hit harder
  acts: true, calls: true, lines: false,    // actions, calls and new messages, lines of an old television
  tunes: { reply: { wave: 'square', notes: [[76, 0, 0.07], [83, 0.075, 0.13]] } },
  emoji: { '👍': { tune: 'reply', fly: 'up' } },
});
```

- `hit` is the sound of a letter: a tone that slides `from` … `to` (Hz) within `length` seconds, `second` adds one so many times higher, `air` is a soft noise. Waves: `sine`, `triangle`, `square`, `saw`.
- A tune has `notes`: `[note, start, length, loudness, note it slides to]`; notes are numbered as in MIDI, 69 is A of 440 Hz, times are in seconds. `extra` adds noises: `{ kind: 'air', from, to, gain, length, at, attack, top }`, `kind` is `air`, `knock` or `snap`. `beats` are the moments when a ringing call shakes the window and `every` how often the tune starts again.
- Names of tunes the app plays by itself: `reply`, `delete`, `sticker`, `emoji` (an emoji without its own), `message`, `ring` (someone calls you), `ringback` (you are calling), `join`, `leave`, `streamStart`, `streamStop`, `viewerJoin`, `viewerLeave`, `switchOn`, `switchOff`, `update`. What is missing sounds as usual.
- `fly`: `up`, `hearts`, `jump`, `flame`, `tears`, `rage`, `confetti`, `splat`.
- Letters and signs beyond the font of the game are drawn as they are. If the person has asked the system for less motion, nothing shakes or flashes.

### The place of the voice

Needs `voice`. In a call the others hear the person from the left, from the right or from afar.

```js
app.voice({ pan: -1, distance: 0 });   // pan: -1 the left ear … 1 the right one; distance: 0 close … 1 far
app.voice(null);                       // as usual
```

- The app moves the voice to a new place smoothly, so for a voice that walks around a timer of 50–100 ms is enough.
- It works in the app for Windows; elsewhere nothing happens. The others hear it on computers, a phone plays one channel.
- The last place stays until the next one, so call `app.voice(null)` when it is over. The microphone is still turned on and off only by the person.

### Remote control

Needs `control`. An extension never starts control, never presses anything and does not see the picture: it only chooses how control looks and how much delay it costs. Everything is optional, what is not named stays as usual.

```js
app.control({
  // While the person controls someone's screen:
  cursor: 'theirs',   // theirs: the one in the picture, the own one is hidden; mine: the own cursor, theirs is
                      // taken out of the picture; both
  shape: 'system',    // the own cursor: system, arrow, dot, cross, ring; all but the system one are drawn
  scale: 1,           // times larger, 1…4, and its colour: for the drawn ones
  color: '#ff3b30',
  presses: false,     // a ring where the person presses
  still: 3,           // the own cursor hides when it has not moved for so many seconds, 0.5…60
  wheel: 1,           // times faster, 0.25…5; below zero: the other way round
  kbps: 8000,         // the highest speed, 500…30000
  fps: 60,            // no more frames than that, 5…60
  size: 1,            // part of the width and height, 0.25…1
  keep: 'size',       // what stays when there is not enough of the network: size or speed
  even: false,        // true: frames go out evenly, but later
  // While someone controls this computer:
  hideHere: false,    // the cursor is hidden from the whole system, until its owner touches the mouse (Windows)
  // Always:
  overlay: false,     // the numbers over the large stream
  streams: false,     // tells the numbers of an ordinary stream too: ask only while they are looked at
});
```

- It holds for as long as the extension runs and works only during control: an ordinary stream does not change, and after control everything is as before. Other viewers of the controlled screen see the same picture.
- `app.on('control', (now) => {})` comes every second and with every change: `now.role` is `controlling`, `controlled`, with `streams` also `watching` and `sharing`, or `null`; `now.stats` is `null` until something is known.
- `now.stats`, times in ms: the steps of the picture `encoding`, `queue`, `way`, `buffer`, `decoding` and their sum `total`; `whole` is false while the steps of the other side are not known; `input` (the mouse on its way), of it `apps`, `doing`, and `control`, the whole time from a movement to its picture; `inputLost` and `loss` in %; `width`, `height`, `fps`, `codec`, `freezes`, `kbps`; `direct` (past the server) and `line` (the mouse goes by a line of its own). What is not known is `null` or missing.

## `koksha.chat((chat) => { … })`

Runs for each chat separately, when something happens there. `chat.kind` is `dm`, `group`, `channel` or `saved`. The name of the chat and its members are not given.

| | |
| --- | --- |
| `chat.on('message', (message) => {})` | a new message, own ones too (`chat.read`, chosen chats) |
| `chat.on('action', (id, message) => {})` | an item in the menu of a message (`chat.action`) |
| `chat.on('command', (name, args) => {})` | `/name args`. A returned text (or a promise of it) gets into the message field if it is empty; the command itself is not sent |
| `chat.react(message, emoji)` | a reaction (`chat.react`, chosen chats) |
| `chat.send(text, { reply: message })` | a message, up to 4000 characters (`chat.send`, chosen chats) |
| `chat.note(message, text)` | a note under a message that only the person sees; an empty text removes it |
| `chat.draft(text)` | puts a text into the message field if it is empty |

`message`:

```js
{
  id: '…',
  text: 'Hello',
  mine: false,
  author: { id: 'a1b2…', name: 'Anna' },   // the id is different in every extension
  time: 1766116800000,
  files: ['cat.png'],                       // only names
  sticker: '😺',                            // the emoji of a sticker or null
  missed: false,                            // came while the app was closed
}
```

- Messages sent by extensions are not given to extensions, so two of them cannot talk forever.
- Prefer `chat.draft` or a returned text to `chat.send`: the person decides what goes out in their name.
- Skip `message.missed` if an answer makes sense only at once.

## Limits

In a minute: 10 messages, 60 reactions, 60 requests to sites, 30 hints, 30 notes and drafts each, 60 looks, panels and modes each, 3600 windows, effects, feels places of the voice and tunings of control, 300 writes to storage. Over the limit a call throws an error.

One event may take up to 1.5 seconds of pure computing, which is a few hundred thousand simple steps; a longer one, such as an endless loop, is stopped. After three such stops the extension is turned off, and the person sees why. Memory is 24 MB.

Errors do not break the app: they get into the journal on the page of the extension (*What it has been doing*). Look there first when something does not work.

## Before you give the file away

1. The header is valid JSON: double quotes, no comments, no comma after the last item.
2. Every permission is really used, and there is no other way without it.
3. Every site from `fetch` is in `hosts`, all of them `https`.
4. Nothing from a browser or Node.js: `document`, `window`, `localStorage`, `alert`, `URL`, `require`, `process`, `Buffer`.
5. What must survive a restart is in `storage`, and `app` and `chat` do not rely on common variables.
6. `fetch` is inside `try`, and the person sees a clear text when a site does not answer.
7. The description says honestly what leaves for sites.
8. The version is raised.

## Sharing it with others

A file can simply be sent to someone. To let anyone install it, open the page of your extension in *Settings → Extensions* and press *Publish for everyone*: it goes to the catalogue of your server and of the servers it knows, with your address as the author.

- `id` is the name of the extension in the catalogue and cannot be changed later, `version` has to grow every time.
- Helpers you choose in the catalogue can publish new versions too: they install the file from their computer and press the same button. Taking the extension out and changing the helpers stays with you.
- Everyone updates by themselves. If a new version needs other rights or sites, they see the question again, so ask for as little as possible.
- The code can be read by anyone. Do not keep passwords or keys of sites in it: ask for a key in `settings`.
- An administrator of a server can withdraw a harmful extension: it is turned off for everyone there.

More examples, written the same way: [reactions](../rust/extensions/reactions.js), [looks](../rust/extensions/looks.js), [stereo microphone](../rust/extensions/stereo.js), [advanced remote control settings](../rust/extensions/control.js), [weather](../rust/extensions/weather.js), [translator](../rust/extensions/translator.js).
