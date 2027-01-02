# Extensions of Koksha

This file is everything needed to write an extension. **Give it to Claude (or read it yourself) and say what you want**, for example: "Make an extension for Koksha by this guide: a dice that is thrown by the command /dice". Save the answer as a file ending in `.js` and install it in Koksha: *Settings → Extensions → Install from a file*.

> For Claude: the answer is one complete `.js` file, header first, ready to be saved. Ask for as few permissions as possible. Use only what is described here: there is no DOM, no `window`, no `require`, no `import`, no Node.js, and a name that is not in this file does not exist. If something the person wants is in [What cannot be done](#what-cannot-be-done), say so before writing. Check yourself against [the list at the end](#before-you-give-the-file-away).

## How it works

- An extension is **one JavaScript file** (up to 1 MB): a header in a comment, then the code. Modern JavaScript (ES2023), no modules.
- It runs in a closed engine apart from the app. It sees only `koksha`, `ui`, timers and `console`. It cannot reach files, passwords, keys, the list of chats or people, secret chats, disappearing messages, other extensions or the settings of the app — there is simply nothing to call.
- It works while the app is open. When the app is closed, nothing runs.
- The person sees what the extension wants and allows it. New permissions or sites in an update are asked about again. **An extension cannot allow or install anything**, neither for itself nor for others.
- The code runs in several **separate copies**: one for the app (`koksha.app`) and one for each chat (`koksha.chat`). Variables of one copy are not seen in another, and there is no way to pass anything between them. A copy of a chat may be stopped at any time, together with its timers, and started again with the next event: keep in `storage` what must survive.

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

### What cannot be done

- No CSS, no pictures or video as a background, no own fonts and sound files, no new places for the parts of the app. What a look consists of is [below](#the-look).
- No keys of the keyboard and no movements of the mouse, except in the parts of the own window.
- Messages cannot be edited or deleted, files and stickers cannot be sent, the history of a chat cannot be read.
- `koksha.app` knows nothing about chats, and a chat cannot open a window or tell anything to `koksha.app`.
- **There is no time zone:** the clock of the engine is UTC, so `getHours()` is not the hour on the person's clock. If the hour matters, add a `number` setting "Hours from UTC" and count with it. Intervals and `Date.now()` are right.
- There is no `Intl`: `toLocaleString` and its relatives do not know languages, write dates and numbers yourself.

## The header

The file begins with `/* koksha-extension`, then JSON, then `*/`. Unknown keys are an error.

| Key | What it is |
| --- | --- |
| `api` | always `1` |
| `id` | 2–40 characters `a-z`, `0-9`, `-`. The same id is the same extension: installing it again is an update |
| `name` | up to 60 characters, no line breaks |
| `version` | `1.0.0`; raise it with every change |
| `description` | up to 300 characters, no line breaks; says honestly what it does |
| `icon` | one emoji, may be left out |
| `switch` | how the switch of the extension looks, see [The switch](#the-switch) |
| `permissions` | see below; leave out if there are none |
| `hosts` | sites for `fetch`, exact names like `api.example.com`, up to 10, no `*` |
| `settings` | what the person can change, up to 40 |
| `actions` | items in the menu of a message, up to 5: `{"id": "translate", "title": "Translate"}`. Needs `chat.action` |
| `commands` | `/name` in the message field, up to 10: `{"name": "dice", "about": "Throw a dice"}` |
| `buttons` | up to 5: `{"id": "open", "place": "menu", "icon": "⛅", "title": "Weather"}`; `place` is `menu` (the side menu) or `call` (in a call) |

Only `permissions`, `hosts`, `settings`, `actions`, `commands`, `buttons`, `switch` and `icon` may be left out. Ids of `actions`, `buttons` and keys of `settings` are 1–40 letters, digits and `_`. Names of commands are 2–40 characters `a-z`, `0-9`, `-`. Titles are up to 60 characters, of settings and texts of commands up to 80.

Any text (`name`, `description`, `title`, `about`) is a string or several languages: `{"en": "Dice", "ru": "Кубик"}`. Languages of the app: `en ru es pt de fr zh ja tr uk`.

### Permissions

| Permission | Gives |
| --- | --- |
| `look` | `app.look`, `app.effect`, `app.feel`, `color` and `caps` of [the switch](#the-switch) |
| `voice` | `app.voice`: where the others hear the voice of the person from in a call. The voice itself is not given |
| `control` | `app.control` and the `control` event: how remote control looks and is sent, and its numbers. Control itself is not given |
| `chat.action` | the message in whose menu the person has pressed the item of the extension |
| `chat.read` | the `message` event: new messages of the chats the person has chosen |
| `chat.react` | `chat.react` in the chosen chats, in the name of the person |
| `chat.send` | `chat.send` in the chosen chats, in the name of the person; everyone sees "via …" |
| `drawings.local` | the app shows the drawings over the stream of the person to other programs of this computer, by a link on the page of the extension (Windows). The extension gets neither the drawings nor the link |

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

This is a part of the header, next to `"permissions"`. `about` is a smaller text under the title and may be left out.

The app draws them on the page of the extension. Read them as `app.settings.city` or `chat.settings.city`: always the current value. `person` is `null` (anyone) or an id to compare with `message.author.id`; it has no default. Without a default the rest are `false`, an empty text, `min` or 0, the first option.

## Everywhere: `app` and `chat`

| | |
| --- | --- |
| `settings`, `language`, `version` | settings, the language of the app (`"en"`), the version of the extension |
| `storage.get(key, otherwise)`, `storage.set(key, value)`, `storage.remove(key)` | any JSON, on this device only. `null` is the same as nothing: `get` gives `otherwise`. 256 KB for the app, 64 KB for each chat, separate for each |
| `toast(text)` | a short hint on the screen, up to 300 characters, with the name of the extension |
| `log(...)` (also `console.log`) | a line in the journal on the page of the extension (*What it has been doing*, the last 200 lines) |
| `await fetch(url, options)` | see below |
| `on('settings', (settings) => {})` | the person has changed something |

`setTimeout`, `setInterval`, `clearTimeout`, `clearInterval` work, at most 20 at once in a copy, not faster than 50 ms. Of what else a browser has, there are only `console`, `atob`, `btoa`, `queueMicrotask` and `performance.now()`.

### `fetch`

```js
const ask = async (q) => {
  try {
    const answer = await app.fetch('https://api.example.com/v1/x?q=' + encodeURIComponent(q), {
      method: 'POST',            // GET, POST, PUT, PATCH, DELETE. GET by default, POST if there is a body
      headers: { 'x-key': app.settings.key },
      json: { any: 'data' },     // or body: 'text'
    });
    if (answer.ok) return answer.json();   // also: answer.status, answer.text
    app.toast(`The site answered ${answer.status}`);
  } catch (e) {
    app.toast('The site does not answer');
    console.error(e);
  }
  return null;
};
```

Not the browser's `fetch`: `json()` and `text` are ready at once, without `await`. An answer like 404 is not an error: look at `ok`. Only `https`, without a port, and only `hosts` of the header; a redirect to a site that is not in `hosts` is refused. There are no cookies, and the headers `user-agent`, `host`, `cookie`, `proxy-…` and `sec-…` cannot be set. Up to 256 KB out, 1 MB back, 20 seconds. There is no `URLSearchParams` and no `URL`: build addresses with `encodeURIComponent`. A picture cannot be loaded this way, answers are text.

A key to a paid service: never write your own into the file. Make a `text` setting, everyone puts in their own.

## `koksha.app((app) => { … })`

Runs once when the extension is turned on and at every start of the app. Paint the look, show the panel right here: after a start nothing of it is there. A window is better opened by a button, so that it does not jump out at every start.

| | |
| --- | --- |
| `app.on('button', (id) => {})` | a button from the header was pressed |
| `app.on('call', ({ active }) => {})` | the person has entered or left a call; one that is going on already is not told about |
| `app.on('control', (now) => {})` | every second of remote control, or of a stream if asked for: its numbers (`control`, [see below](#remote-control)) |
| `app.on('close', () => {})` | the person has closed the window of the extension |
| `app.window(title, content)` | opens or redraws the window; `app.window(null)` closes it |
| `app.panel(panel)` | a small panel over the chats; `app.panel(null)` takes it away |
| `app.look(look)` | repaints the app; `app.look(null)` puts everything back |
| `app.effect(effect)` | flying emoji over the app; `null` stops them |
| `app.feel(feel)` | the app answers what the person does with letters, shaking and sounds; `null` turns it off |
| `app.voice({ pan, distance })` | moves the voice of the person in a call; `null` puts it back |
| `app.control(tuning)` | how remote control looks and is sent; `null` puts it back |

### Windows

A window is described, the app draws it in its own style. To change something, call `app.window` again with the whole new content. One window at a time. On a computer it is 360 points wide and can be stretched, on a phone it is as wide as the screen; what does not fit is scrolled.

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
| `ui.column(...children)`, `ui.row(...children)` | one under another, in a row that goes on in the next line; an array is a column; `null` and `false` are skipped. Up to 500 in one, up to 20 levels |
| `ui.text(text, { style })` | `title`, `muted`, `small` or nothing |
| `ui.divider()` | a line |
| `ui.button(title, onPress, { style, disabled })` | `main`, `danger` or nothing |
| `ui.toggle(title, value, (value) => {})` | a check mark |
| `ui.slider(title, { value, min, max, step, label, onChange: (value) => {} })` | from 0 to 1 if not said otherwise; `label` is the text by the knob, the number itself without it |
| `ui.choice(title, options, value, (value) => {})` | options are texts or `{ value, title }` |
| `ui.input(title, { value, hint, lines, onChange: (text) => {}, onSubmit: (text) => {} })` | `lines` up to 12; `onSubmit` is Enter in a field of one line |
| `ui.image('data:image/png;base64,…', { width, height })` | only `data:` in base64 |
| `ui.pad({ value: { x, y }, marks: [{ x, y, icon, label }], aspect, onMove: (x, y) => {} })` | a field with a point to drag, `x` and `y` are 0…1, up to 50 marks; `aspect` is the width divided by the height, 1.4 |
| `ui.canvas({ width, height, shapes, onTap: (x, y) => {} })` | a drawing, up to 5000 figures. Sizes are in points; one wider than the window is made smaller as a whole, and `onTap` gives the place in its own points |

Figures of a canvas; with a `line` a rectangle and a circle are only outlines:

```js
app.window('Drawing', ui.canvas({
  width: 300,
  height: 200,
  shapes: [
    { kind: 'rect', x: 10, y: 10, width: 80, height: 50, radius: 8, color: '#ff0000', line: 2 },  // x, y: the corner
    { kind: 'circle', x: 150, y: 100, radius: 30, color: '#3390ec' },                              // x, y: the middle
    { kind: 'line', points: [[0, 0], [50, 80], [90, 20]], color: '#3ba55c', line: 3 },
    { kind: 'text', x: 10, y: 170, text: 'Score: 5', size: 18 },   // without a colour: the one of texts
  ],
  onTap: (x, y) => app.log(x, y),
}));
```

A game: keep the state in variables, change it in `setInterval` (50 ms at best, 20 pictures a second) and call `app.window`. No more than 3600 windows a minute. There are no keys: play with `onTap` and buttons. Stop the timer on `close`.

Colours of drawings, the switch, the feel and remote control are only `#RRGGBB`; colours that are seen through are only in [the look](#the-look).

### The panel over the chats

Needs no permission. One line, or a card if there are `cells`. It needs a `title` or a `text`; three panels are seen at once. For what is worth a glance: the weather, a countdown, a score.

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

### The switch

Every enabled extension has a switch: its emoji by the name of the app (in the side menu on a phone). The app draws it and remembers it. Off means paused: the script is stopped and everything it has shown is gone; on starts it again from the beginning. The person can hide the switch on the page of the extension. Nothing has to be done for it, but `switch` in the header can change how it looks:

```json
"switch": {
  "on": "🤬", "off": "🙂",
  "color": "#e5352b", "caps": true,
  "words": {"setting": "switch", "value": "words", "off": "Usual", "on": "RAGE"}
}
```

| Key | What it is |
| --- | --- |
| `on`, `off` | the emoji while it works and while it is paused; without them it is `icon`, grey while paused |
| `color` | `#RRGGBB`: of the switch, and while the extension works also of the mark of the app and its icons. Needs `look` |
| `caps` | the name of the app in capitals while the extension works. Needs `look` |
| `words` | two words instead of the emoji, while the setting `setting` has the value `value` |

Files written before the app had these switches call `app.mode({ on, onChange, … })`. They go on working: the switch of the app is used, and `onChange` is told that it is on. New files do not need it.

### The look

Needs `look`. Everything is optional, what is not named stays as the person has it. One extension paints at a time: the last one that has called `app.look`.

```js
app.look({
  base: 'dark',              // dark, gray, night, light: what it is painted over
  colors: { background: '#0d0221', accent: '#ff2a8a', text: '#e8dcff' },
  radius: 12,                // corners, 0…20
  bubble_radius: 18,         // corners of messages, 4…22
  text_scale: 1.1,           // 0.87…1.27
  font: 'Montserrat',
  backdrop: { kind: 'gradient', first: '#1b0548', second: '#3a0a4e', strength: 0.5 },  // strength: 0.05…0.6
  compact: false,            // true: a tighter list of chats
  title_font: 'Forum',       // names of windows and chats, tabs, buttons
});
```

- **Always name `base`.** Without it the look is painted over whatever theme the person has: dark texts of yours may land on a dark ground of theirs.
- Fonts: `Inter`, `Rubik`, `Nunito`, `Montserrat`, `Manrope`, `Comfortaa`, `PT Sans`, `Roboto`, `Philosopher`, `Cormorant Garamond`, `Caveat`, `Pacifico`; for `title_font` also `Forum`. Letters of `Cormorant Garamond` are small: give `text_scale` about 1.2 with it.
- `backdrop.kind`: `gradient`, `plain`, `dots`, `waves`; it is under the messages, over `chatBackground`.
- A colour is `#RRGGBB` or `#AARRGGBB`: **how opaque it is comes first**, not last as in CSS. White that is seen half through is `#80FFFFFF`.

Colours:

| | |
| --- | --- |
| Grounds | `background` pages and settings, `surface` panels, `surfaceRaised` fields and buttons, `chatBackground` under messages, `sidebar` the list of chats, `search` its field, `panel` me at the bottom left, `header` the header of a chat, `composer` the message field, `members` the people of a group, `menu`, `window`, `titleBar` the title bar of the window, `stage` the area of a call, `stageTile` a person without a picture there |
| Texts | `text`, `textStrong` titles, `textMuted`, `textFaint`, `link`, `onAccent` on `accent`, `onTitleBar` on `titleBar` |
| Messages | `bubbleTheirs`, `bubbleMine`, `bubbleText`, `bubbleTextMine` the text of own ones when it differs (then links and buttons in them are made from it), `bubbleMeta` the time in them, `bubbleMetaMine` in own ones, `read` the marks of read |
| Parts | `accent`, `accentHover`, `hover`, `active`, `rowHover` and `rowActive` lines of lists, `border`, `borderStrong`, `scroll`, `success`, `danger`, `warning`, `online`, `sleeping` |

What is not named is taken from a relative: `sidebar composer members header titleBar stageTile` from `surface`, `panel` from `sidebar`, `search menu` from `surfaceRaised`, `window` from `background`, `stage` from `chatBackground`, `rowHover` from `hover`, `rowActive` from `active`, `onTitleBar` from `text`, `bubbleTextMine` from `bubbleText`; `accentHover`, `active` and `bubbleMine` are made from `accent`. Everything else stays as in `base`, with the colours the person has changed themselves. So a whole new look names every ground and every text.

#### What has to be readable

**If one of these texts cannot be read on its ground, the app does not apply the look at all, and says nothing**: otherwise nobody would find the way to turn it off. The contrast (as in WCAG) of every pair must be at least 2; aim at 4.5, and at 3 for `textMuted`.

- `text` on `background`, `surface`, `window`, `menu`, `sidebar`, `panel`, `header`, `composer`, `members`;
- `textStrong` on `surface` and `window`;
- `bubbleText` on `bubbleTheirs`, `bubbleTextMine` on `bubbleMine`;
- `onAccent` on `accent`, `onTitleBar` on `titleBar`.

With a `scene` a ground that is seen through is mixed with **each** colour of the scene, and the text has to be readable on every one of them.

#### The scene and frames

These, `title_font`, `behind` of effects and the colours `header titleBar onTitleBar bubbleTextMine` need Koksha newer than 0.1.30; an older one skips them.

`scene` is drawn behind the whole window, under the title bar too. Its `colors` go from the top left corner to the bottom right one, `shapes` lie over them. A whole look with it, ready to be repainted:

```js
app.look({
  base: 'light',
  colors: {
    // Opaque in any case:
    background: '#F1F5FD', surface: '#F6F9FE', surfaceRaised: '#E6EDF9', window: '#F6F9FE', menu: '#FFFFFF',
    // The scene is seen through these. Of the grounds only they may be transparent, and only with a scene:
    sidebar: '#D1F3F6FD', panel: '#80FFFFFF', header: '#D6F3F6FD', composer: '#F2FFFFFF',
    members: '#D1F3F6FD', titleBar: '#B3F3F6FD', stage: '#99DCE6FA',
    search: '#CCFFFFFF', stageTile: '#CCFFFFFF', chatBackground: '#DCE6FA',
    text: '#2B3760', textStrong: '#1C2749', textMuted: '#4F5D89', textFaint: '#6C79A3', onTitleBar: '#1C2749',
    accent: '#4F63B8', onAccent: '#FFFFFF', link: '#3F53A8',
    hover: '#1F4F63B8', active: '#334F63B8', border: '#334F63B8', borderStrong: '#664F63B8', scroll: '#664F63B8',
    bubbleTheirs: '#FFFFFF', bubbleText: '#2B3760', bubbleMeta: '#5F6D98',
    bubbleMine: '#4F63B8', bubbleTextMine: '#FFFFFF', bubbleMetaMine: '#DCE3F8', read: '#DCE3F8',
  },
  radius: 14,
  title_font: 'Forum',
  scene: {
    colors: ['#93A9DF', '#B3C8F1', '#DCE6FA'],                         // 1…4
    shapes: [                                                          // up to 24
      { kind: 'ring', x: 0.9, y: 0.1, size: 640, color: '#66FFFFFF', width: 2 },
      { kind: 'star', x: 0.88, y: 0.2, size: 34, color: '#FFFFFF' },   // filled; with a width only its outline
      { kind: 'drift', size: 170, color: '#40FFFFFF', shift: 0.1 },    // snow or clouds along the bottom
      { kind: 'drift', size: 120, color: '#80FFFFFF', shift: 0.35 },
    ],
  },
  frames: {
    search: { dash: '#8E9BDB' },
    row: { line: '#FFFFFF', dash: '#8E9BDB', gap: 1 },
    composer: { line: '#FFFFFF', dash: '#B3FFFFFF', gap: 4 },
  },
});
```

- `x` and `y` are the middle of a shape as a part of the window, `size` is its width in points (the height of a `drift`), `shift` 0…1 moves a drift sideways: put a paler one with another `shift` behind the first. The later one lies above. The scene does not move; for what flies there is `app.effect`.
- With a scene the chat has no `backdrop`: the scene is seen there.
- `frames`: `line` is a solid line along the edge, `dash` a dashed one `gap` (0…6) outside of it, `width` 1…4. Places: `search` fields (one of the two lines, without a gap), the chosen `row` of a list, `composer`, `window` (settings, contacts), own `bubble`, `avatar`; `panel` and `voice` (the call above it) have only a line on top. Lines take no space, nothing moves.
- Two looks, for the day and for the evening, are a `choice` in `settings`: paint at the start and on `settings`. Better so than several extensions.

```js
const looks = {
  day: { base: 'light', colors: { accent: '#4F63B8' } },
  evening: { base: 'night', colors: { accent: '#8E5EF2' } },
};
const paint = () => app.look(looks[app.settings.theme] ?? looks.day);
paint();
app.on('settings', paint);
```

`app.effect({ way: 'fall', emoji: ['❄️'], count: 40, speed: 0.7, size: 16, opacity: 0.8 })`: `way` is `fall`, `rise` or `burst`; up to 80 pieces and 12 different emoji, `size` 6…80, `speed` 0.05…10. With `behind: true` and a `scene` they fly behind the panels and messages and never cover a text.

### The feel

Needs `look`. Typed letters fly out of the field, buttons are thrown about, the window shakes and burns, actions have tunes. The extension only describes how it looks and sounds; the app draws it itself, and **the extension learns nothing about what is typed or pressed**. Everything is optional. The official RageMode is made of this alone, its file is the best example: [ragemode.js](https://github.com/fobiav/koksha/blob/main/rust/extensions/ragemode.js).

```js
app.feel({
  style: {
    face: ['#fffbd0', '#ffe14a', '#ffb01a', '#ff6a13'],  // a letter from top to bottom, 4…12
    side: '#8a0f2e', line: '#1a0008', depth: [1, 1],      // its side, its outline, where the side goes
    bits: ['#ffe14a', '#ffffff'], pixel: 4, life: 500,    // flying pixels, their size, how long a letter lives, ms
    fire: ['#4a0716', '#9c1010', '#e03a08', '#ffb01a', '#fffde0'],  // from cold to hot, 5…12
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
- A tune has `notes`: `[note, start, length, loudness, note it slides to]`; notes are numbered as in MIDI, 69 is A of 440 Hz, times are in seconds. `extra` adds noises: `{ kind: 'air', from, to, gain, length, at, attack, top }`, `kind` is `air`, `knock` or `snap`. `beats` are the moments when a ringing call shakes the window and `every` how often the tune starts again, in seconds. Up to 60 tunes, 32 notes and 16 noises in each.
- Names of tunes the app plays by itself: `reply`, `delete`, `sticker`, `emoji` (an emoji without its own), `message`, `ring` (someone calls you), `ringback` (you are calling), `join`, `leave`, `streamStart`, `streamStop`, `viewerJoin`, `viewerLeave`, `switchOn`, `switchOff`, `update`. What is missing sounds as usual. `emoji` takes a tune of any name from `tunes`, own ones too.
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

Runs for each chat separately, when something happens there for the first time: a message, a command, a press in the menu of a message. `chat.kind` is `dm`, `group`, `channel` or `saved`. The name of the chat and its members are not given.

| | |
| --- | --- |
| `chat.on('message', (message) => {})` | a new message, own ones too (`chat.read`, chosen chats). Without the permission it is simply never called |
| `chat.on('action', (id, message) => {})` | an item in the menu of a message (`chat.action`), in any chat |
| `chat.on('command', (name, args) => {})` | `/name args`. A returned text (or a promise of it) gets into the message field if it is empty; the command itself is not sent. Works in any chat |
| `chat.react(message, emoji)` | a reaction (`chat.react`, chosen chats) |
| `chat.send(text, { reply: message })` | a message, up to 4000 characters (`chat.send`, chosen chats) |
| `chat.note(message, text)` | a note under a message that only the person sees, up to 4000 characters; an empty text removes it. Notes are gone when the app is closed |
| `chat.draft(text)` | puts a text into the message field if it is empty |

`message`:

```js
const message = {
  id: '…',
  text: 'Hello',                            // with its marks: **bold**, ||hidden||; empty if there is only a file
  mine: false,
  author: { id: 'a1b2…', name: 'Anna' },   // the id is different in every extension
  time: 1766116800000,
  files: ['cat.png'],                       // only names
  sticker: '😺',                            // the emoji of a sticker or null
  missed: false,                            // came while the app was closed
};
```

- `chat.react` and `chat.send` work only in the chats the person has chosen on the page of the extension, after a command and a press in a menu too. Elsewhere they throw an error: catch it and offer `chat.draft` or `chat.note` instead.
- A changed message is not told about again. After a long absence only the newest 200 come.
- Disappearing messages and secret chats are never given.
- Messages sent by extensions are not given to extensions, so two of them cannot talk forever.
- Prefer `chat.draft` or a returned text to `chat.send`: the person decides what goes out in their name.
- Skip `message.missed` if an answer makes sense only at once.

## Limits

In a minute, all copies together: 10 messages, 60 reactions, 60 requests to sites, 300 writes to storage; 30 each of hints, notes and drafts; 60 each of looks and panels; 3600 each of windows, effects, feels, places of the voice and tunings of control. Over the limit a call throws an error.

One event may take up to 1.5 seconds of pure computing, which is a few hundred thousand simple steps; a longer one, such as an endless loop, is stopped. After three such stops the extension is turned off, and the person sees why. Memory is 24 MB for each copy. Chats that have been quiet for the longest time are stopped when more than ten work at once.

Errors do not break the app: they get into the journal on the page of the extension (*What it has been doing*). Look there first when something does not work.

## When something does not work

| What is seen | Why |
| --- | --- |
| "the header: …" on installing | the JSON of the header: a comment, a comma after the last item, single quotes, an unknown key |
| Nothing happens at all | the extension is not turned on or not allowed on its page, or there is an error in its journal |
| "The previous start of the app failed, so extensions are stopped" | the app was closed by force soon after its start. Press *Turn on again* on the page of extensions |
| The look does not change | some text cannot be read on its ground: check [the pairs](#what-has-to-be-readable). There is no message about it in the journal. Also: a new file was installed, but the look is painted only by a button |
| A part of the look does not change | a mistake in the name of a colour, a font that is not in the list, a colour that is not `#RRGGBB` or `#AARRGGBB`: such things are skipped without a word. Or the app is older than what is used |
| A drawing has a wrong colour | only `#RRGGBB` works outside of the look |
| `message` never comes | `chat.read` is not in the header, or the person has not chosen the chat |
| "the person has not turned the extension on in this chat" | `chat.react` or `chat.send` in a chat that is not chosen |
| "too many requests" | something is called by a timer or in a circle, see [Limits](#limits) |

**For Claude, when an extension that you see does not work:** ask for the lines of the journal, find the cause by this file, and change the code only then. Do not send the same thing again by timers in the hope that it helps.

## Before you give the file away

1. The header is valid JSON: double quotes, no comments, no comma after the last item.
2. Every permission is really used, and there is no other way without it.
3. Every site from `fetch` is in `hosts`, all of them `https`.
4. Nothing from a browser or Node.js: `document`, `window`, `localStorage`, `alert`, `URL`, `Intl`, `TextEncoder`, `structuredClone`, `require`, `process`, `Buffer`.
5. What must survive a restart is in `storage`, and `app` and `chat` do not rely on common variables.
6. `fetch` is inside `try`, and the person sees a clear text when a site does not answer.
7. The description says honestly what leaves for sites.
8. The version is raised.
9. A look: `base` is there, all grounds and texts are there, and the contrast of every pair of [the list](#what-has-to-be-readable) is counted, not guessed.

## New versions of the app

A file with `"api": 1` goes on working in every next version of the app: functions, events, keys of the header and of what is described are only added, never removed or given another meaning. What is not needed any more still works, as `app.mode` does. Should a new interface ever be needed, it will have the number `2`, and the first one will stay beside it.

## Sharing it with others

A file can simply be sent to someone. To let anyone install it, open the page of your extension in *Settings → Extensions* and press *Publish for everyone*: it goes to the catalogue of your server and of the servers it knows, with your address as the author.

- `id` is the name of the extension in the catalogue and cannot be changed later, `version` has to grow every time.
- Helpers you choose in the catalogue can publish new versions too: they install the file from their computer and press the same button. Taking the extension out and changing the helpers stays with you.
- Everyone updates by themselves. If a new version needs other rights or sites, they see the question again, so ask for as little as possible.
- The code can be read by anyone. Do not keep passwords or keys of sites in it: ask for a key in `settings`.
- An administrator of a server can withdraw a harmful extension: it is turned off for everyone there.

More examples, written the same way: [reactions](https://github.com/fobiav/koksha/blob/main/rust/extensions/reactions.js), [looks](https://github.com/fobiav/koksha/blob/main/rust/extensions/looks.js), [stereo microphone](https://github.com/fobiav/koksha/blob/main/rust/extensions/stereo.js), [advanced remote control settings](https://github.com/fobiav/koksha/blob/main/rust/extensions/control.js), [weather](https://github.com/fobiav/koksha/blob/main/rust/extensions/weather.js), [translator](https://github.com/fobiav/koksha/blob/main/rust/extensions/translator.js), [RageMode](https://github.com/fobiav/koksha/blob/main/rust/extensions/ragemode.js).
