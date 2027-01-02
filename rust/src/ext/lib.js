// The library every extension sees as `koksha` and `ui`. It runs inside the closed engine and has
// no rights of its own: everything it asks for is checked by the app (`door.rs`).
(() => {
  'use strict';
  const door = globalThis.__ask;
  const start = JSON.parse(globalThis.__start);
  delete globalThis.__ask;
  delete globalThis.__start;

  const ask = (request) => {
    const answer = JSON.parse(door(JSON.stringify(request)));
    if (answer && answer.error) throw new Error(answer.error);
    return answer ? answer.value : undefined;
  };
  const text = (v) => (v === undefined || v === null ? '' : String(v));
  const show = (v) => {
    if (v instanceof Error) return `${v.message}\n${text(v.stack)}`;
    if (typeof v === 'string') return v;
    try {
      return JSON.stringify(v) ?? text(v);
    } catch {
      return text(v);
    }
  };
  const failed = (e) => {
    try {
      ask({ op: 'error', text: show(e) });
    } catch {
      // Too many of them.
    }
  };
  const run = (f, ...args) => {
    try {
      const r = f(...args);
      if (r && typeof r.then === 'function') r.then(undefined, failed);
      return r;
    } catch (e) {
      failed(e);
      return undefined;
    }
  };

  let last = 0;
  const next = () => (last += 1);

  // Timers.
  const timers = new Map();
  const later = (f, ms, repeat) => {
    const id = next();
    timers.set(id, { f, repeat });
    try {
      ask({ op: 'timer', id, ms: Math.trunc(Number(ms)) || 0, repeat });
    } catch (e) {
      timers.delete(id);
      throw e;
    }
    return id;
  };
  const drop = (id) => {
    if (timers.delete(id)) ask({ op: 'untimer', id });
  };
  globalThis.setTimeout = (f, ms, ...a) => later(() => f(...a), ms, false);
  globalThis.setInterval = (f, ms, ...a) => later(() => f(...a), ms, true);
  globalThis.clearTimeout = drop;
  globalThis.clearInterval = drop;
  const log = (...a) => ask({ op: 'log', text: a.map(show).join(' ') });
  globalThis.console = { log, info: log, warn: log, error: log, debug: log };

  // Network: only the hosts from the header.
  const waiting = new Map();
  const fetch = (url, options = {}) =>
    new Promise((done, fail) => {
      const id = next();
      let body = options.body;
      const headers = { ...(options.headers ?? {}) };
      if (options.json !== undefined) {
        body = JSON.stringify(options.json);
        headers['content-type'] ??= 'application/json';
      }
      const method = text(options.method || (body === undefined ? 'GET' : 'POST'));
      ask({ op: 'fetch', id, url: text(url), method, headers, body: body === undefined ? undefined : text(body) });
      waiting.set(id, { done, fail });
    });
  const arrived = ({ id, error, status, body }) => {
    const w = waiting.get(id);
    waiting.delete(id);
    if (!w) return;
    if (error) return w.fail(new Error(error));
    w.done({ status, ok: status >= 200 && status < 300, text: body, json: () => JSON.parse(body) });
  };

  // Events.
  const handlers = new Map();
  const on = (names) => (name, f) => {
    if (!names.includes(name)) throw new Error(`there is no event "${name}", only ${names.join(', ')}`);
    if (typeof f !== 'function') throw new Error(`on("${name}") needs a function`);
    if (!handlers.has(name)) handlers.set(name, []);
    handlers.get(name).push(f);
  };
  const fire = (name, ...args) => (handlers.get(name) ?? []).map((f) => run(f, ...args));

  // A window is a tree of plain objects; functions in it get numbers, the app sends them back.
  let calls = new Map();
  // The panel stays when the window is redrawn: their functions are kept apart.
  const kept = new Map();
  const gone = (n) => n === null || n === undefined || n === false;
  // Lists in lists are one list, but a point of a drawing stays a pair.
  const point = (n) => n.length === 2 && n.every((v) => typeof v === 'number');
  const spread = (all) => all.flatMap((n) => (Array.isArray(n) && !point(n) ? spread(n) : [n]));
  const packed = (node, into) => {
    if (typeof node === 'function') {
      const id = next();
      into.set(id, node);
      return { call: id };
    }
    if (Array.isArray(node)) {
      return spread(node).filter((n) => !gone(n)).map((n) => packed(n, into));
    }
    if (node && typeof node === 'object') {
      return Object.fromEntries(
        Object.entries(node)
          .filter(([, v]) => v !== undefined)
          .map(([k, v]) => [k, packed(v, into)]),
      );
    }
    return node;
  };
  const held = (name, value) => {
    const fresh = new Map();
    kept.set(name, fresh);
    return value ? packed(value, fresh) : null;
  };
  const node = (kind, props) => ({ ...props, kind });
  const ui = Object.freeze({
    column: (...children) => node('column', { children }),
    row: (...children) => node('row', { children }),
    text: (value, options) => node('text', { ...options, text: text(value) }),
    divider: () => node('divider', {}),
    button: (title, onPress, options) => node('button', { ...options, title: text(title), onPress }),
    toggle: (title, value, onChange) => node('toggle', { title: text(title), value: !!value, onChange }),
    slider: (title, options) => node('slider', { min: 0, max: 1, ...options, title: text(title) }),
    choice: (title, options, value, onChange) => node('choice', { title: text(title), options, value, onChange }),
    input: (title, options) => node('input', { ...options, title: text(title) }),
    image: (src, options) => node('image', { ...options, src: text(src) }),
    pad: (options) => node('pad', { marks: [], ...options }),
    canvas: (options) => node('canvas', { shapes: [], ...options }),
  });

  let settings = Object.freeze(start.settings);
  const common = {
    get settings() {
      return settings;
    },
    language: start.language,
    version: start.version,
    storage: Object.freeze({
      get: (key, otherwise) => ask({ op: 'store.get', key: text(key) }) ?? otherwise,
      set: (key, value) => ask({ op: 'store.set', key: text(key), value: value ?? null }),
      remove: (key) => ask({ op: 'store.set', key: text(key), value: null }),
    }),
    toast: (value) => ask({ op: 'toast', text: text(value) }),
    log,
    fetch,
  };
  const make = (own) =>
    Object.freeze(Object.defineProperties(own, Object.getOwnPropertyDescriptors(common)));

  const enter = (mode, thing) => (f) => {
    if (start.mode === mode) run(f, thing);
  };

  let switched = false;
  const app =
    start.mode === 'app' &&
    make({
      on: on(['button', 'settings', 'call', 'control', 'close']),
      look: (value) => ask({ op: 'look', value: value ?? null }),
      effect: (value) => ask({ op: 'effect', value: value ?? null }),
      feel: (value) => ask({ op: 'feel', value: value ?? null }),
      voice: (value) => ask({ op: 'voice', value: value ?? null }),
      control: (value) => ask({ op: 'control', value: value ?? null }),
      panel: (value) => ask({ op: 'panel', value: held('panel', value) }),
      // How extensions had their own switch before the app gave one to each of them (`switch` in the
      // header). While the file runs the switch of the app is on, and the extension is told so.
      mode: (value) => {
        if (value && !value.on && typeof value.onChange === 'function' && !switched) {
          switched = true;
          run(value.onChange, true);
        }
      },
      window: (title, content) => {
        const fresh = new Map();
        const value = content ? { title: text(title), content: packed(content, fresh) } : null;
        ask({ op: 'window', value });
        // Presses on the previous picture may still be on their way.
        if (value) for (const [id, f] of calls) if (id > last - 2000) fresh.set(id, f);
        calls = fresh;
      },
    });

  const ofMessage = (m) => (typeof m === 'string' ? m : m && m.id);
  const chat =
    start.mode === 'chat' &&
    make({
      on: on(['message', 'action', 'command', 'settings']),
      kind: start.kind,
      react: (message, emoji) => ask({ op: 'react', message: ofMessage(message), emoji: text(emoji) }),
      send: (value, options = {}) =>
        ask({ op: 'send', text: text(value), reply: ofMessage(options.reply) || undefined }),
      note: (message, value) => ask({ op: 'note', message: ofMessage(message), text: text(value) }),
      draft: (value) => ask({ op: 'draft', text: text(value) }),
    });

  globalThis.koksha = Object.freeze({ app: enter('app', app), chat: enter('chat', chat) });
  globalThis.ui = ui;

  const hear = (e) => {
    switch (e.type) {
      case 'timer': {
        const timer = timers.get(e.id);
        if (!timer) return;
        if (!timer.repeat) timers.delete(e.id);
        run(timer.f);
        return;
      }
      case 'net':
        return arrived(e);
      case 'ui': {
        const f = [calls, ...kept.values()].find((all) => all.has(e.call))?.get(e.call);
        if (f) run(f, ...(e.args ?? []));
        return;
      }
      case 'settings':
        settings = Object.freeze(e.settings);
        fire('settings', settings);
        return;
      case 'command':
        // What the handler returns takes the place of the command in the message field.
        for (const r of fire('command', e.name, e.args)) {
          Promise.resolve(r).then(
            (v) => typeof v === 'string' && run(chat.draft, v),
            () => undefined,
          );
        }
        return;
      case 'close':
        calls = new Map();
        fire('close');
        return;
      case 'action':
        fire('action', e.action, e.message);
        return;
      default:
        fire(e.type, e.value);
    }
  };
  Object.defineProperty(globalThis, '__event', { value: (json) => hear(JSON.parse(json)) });
})();
