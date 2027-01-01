// The desktop app: tray icon, closing to the tray, autostart. The only place
// where the app touches the window and the tray.

import 'dart:async' show unawaited;
import 'dart:convert' show base64Encode;
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'dart:ui' show Rect, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:tray_manager/tray_manager.dart' as tray;
import 'package:window_manager/window_manager.dart';

import '../../l10n/l10n.dart';
import '../language.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' as core show setWindowIcon;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../update/update.dart';
import '../windows/native_windows.dart' show insideScreen, mainWindow;
import '../windows/windows.dart';
import 'close_button.dart';

/// Command line switch: start without a window (used by autostart).
const hiddenArg = '--hidden';

/// What the main window is now.
enum WindowShape {
  full(Size(1280, 720), minimum: mainWindowMinimum),

  /// One screen at a time; wider it would be the full one.
  compact(Size(360, 600), minimum: Size(320, 440), maximum: Size(600, 4000)),

  /// Only the call.
  mini(Size(360, 240), minimum: Size(240, 160));

  const WindowShape(this.size, {required this.minimum, this.maximum = Size.zero});

  /// Until the person makes another.
  final Size size;
  final Size minimum;

  /// Nothing: as large as one likes.
  final Size maximum;
}

/// Who changes the shape of the main window.
abstract interface class WindowShaper {
  /// The size to take in a shape that the window has not had yet.
  void remember(WindowShape shape, Size size);

  void reshape(WindowShape next, {bool onTop});

  /// The shape and the size the person gave the window; `null` while it is hidden or maximized.
  (WindowShape, Size)? get plain;
}

/// The app window and tray.
class DesktopShell implements WindowShaper {
  DesktopShell({required this.closeToTray, required this.texts, this.onUpdate});

  /// The close button hides the window instead of quitting.
  final bool Function() closeToTray;

  /// Texts in the current language.
  final L10n Function() texts;

  /// "Check for updates" in the tray menu; `null`: there is no such item.
  final void Function()? onUpdate;

  Window? _window;
  tray.TrayIcon? _tray;

  /// Items of the tray menu with their texts.
  final _items = <(tray.MenuItem, String Function(L10n l))>[];
  tray.Menu? _menu;
  bool _quitting = false;

  void start() {
    final l = texts();
    _window = mainWindow();
    _limit();
    if (_window case final w?) onCloseButton(w, keep: () => !_quitting && closeToTray(), hide: w.hide);

    final icon = tray.TrayIcon.create();
    if (icon == null) return;
    icon.icon = _trayAsset();
    icon.setTooltip(l.appName);
    final menu = tray.Menu.create();
    if (menu != null) {
      menu.addItem(_item((l) => l.trayOpen, show));
      if (onUpdate case final update?) {
        menu.addItem(
          _item((l) => l.updateCheck, () {
            show();
            update();
          }),
        );
      }
      menu.addSeparator();
      menu.addItem(_item((l) => l.trayQuit, quit));
      icon.setContextMenu(menu);
      // On Linux the panel itself shows the menu and needs an ordinary click.
      icon.setContextMenuTrigger(
        Platform.isLinux ? tray.ContextMenuTrigger.clicked : tray.ContextMenuTrigger.rightClicked,
      );
    }
    icon.addListener((e) {
      if (e is tray.TrayIconClickedEvent || e is tray.TrayIconDoubleClickedEvent) show();
    });
    icon.setVisible(true);
    _tray = icon;
    _menu = menu;
  }

  tray.MenuItem _item(String Function(L10n l) label, void Function() onClick) {
    final item = tray.MenuItem.createWithLabelAndType(label(texts()), tray.MenuItemType.normal)!;
    item.addListener((e) {
      if (e is tray.MenuItemClickedEvent) onClick();
    });
    _items.add((item, label));
    return item;
  }

  /// The language changed: the tray menu gets new texts.
  void relabel() {
    for (final (item, label) in _items) {
      item.label = label(texts());
    }
  }

  /// Show the window and bring it to the front.
  void show() {
    final w = _window;
    if (w == null) return;
    if (w.isMinimized) w.restore();
    w.show();
    w.focus();
  }

  void hide() => _window?.hide();

  /// Hide the window I am in, otherwise bring it to the front.
  void toggle() => _window?.isFocused == true ? hide() : show();

  /// Unread count and the microphone in a call on the taskbar button (`badge` is a
  /// PNG picture, `null` removes it) and in the tray hint.
  void setUnread(int count, Uint8List? badge) {
    final l = texts();
    _tray?.setTooltip(count == 0 ? l.appName : l.trayUnread(l.appName, count));
    final taskbar = _window?.taskbar;
    if (taskbar == null) return;
    taskbar.setOverlayIcon(
      badge == null ? null : tray.Image.fromBase64(base64Encode(badge)),
      count == 0 ? '' : l.unreadCount(count),
    );
    taskbar.dispose();
  }

  /// Tray icon (PNG); `null` for the usual one.
  void setTrayIcon(Uint8List? png) =>
      _tray?.icon = png == null ? _trayAsset() : tray.Image.fromBase64(base64Encode(png));

  /// The icon of the windows on the taskbar (Windows): a large and a small PNG, empty for the usual
  /// one.
  void setWindowIcon(List<Uint8List> pictures) =>
      core.setWindowIcon(large: pictures.firstOrNull, small: pictures.lastOrNull);

  static tray.Image? _trayAsset() =>
      tray.ImageAsset.fromAsset(Platform.isWindows ? 'assets/tray/tray.ico' : 'assets/tray/tray_64.png');

  WindowShape _shape = WindowShape.full;

  /// The shape the small window returns to, and whether that one stays on top.
  (WindowShape, bool)? _underMini;

  /// Where the window was in the other shapes, and how large it has to be when it comes there.
  final _places = <WindowShape, Rect>{};
  final _sizes = <WindowShape, Size>{};
  bool _wasMaximized = false;

  @override
  void remember(WindowShape shape, Size size) => _sizes[shape] = size;

  @override
  (WindowShape, Size)? get plain {
    final w = _window;
    if (w == null || !w.isVisible || w.isMinimized || w.isMaximized || w.isFullScreen) return null;
    return (_shape, w.bounds.toRect().size);
  }

  @override
  void reshape(WindowShape next, {bool onTop = false}) {
    final w = _window;
    if (w == null) return;
    // Changed under the small window: it takes effect when that one goes.
    if (_underMini != null && next != WindowShape.mini) {
      _underMini = (next, onTop);
      return;
    }
    final from = _shape;
    final maximized = w.isMaximized;
    if (next != from) {
      if (maximized) w.unmaximize();
      if (from == WindowShape.full) _wasMaximized = maximized;
      _places[from] = w.bounds.toRect();
      _shape = next;
    }
    _limit();
    final now = w.bounds.toRect();
    // The small one is always in the corner of the window it was made of.
    final place = next == from || next == WindowShape.mini ? null : _places[next];
    // Only the first time in its own shape: later the person has made another size.
    final size = _sizes.remove(next) ?? (next == from ? now.size : next.size);
    if (place != null || size != now.size) {
      // The bottom right corner stays where it was.
      w.bounds =
          (place ??
                  insideScreen(
                    Rect.fromLTWH(now.right - size.width, now.bottom - size.height, size.width, size.height),
                  ))
              .toNative();
    }
    w.isAlwaysOnTop = onTop;
    if (next == WindowShape.full && next != from && _wasMaximized) w.maximize();
  }

  /// How small and how large the window can be made.
  void _limit({bool none = false}) {
    final w = _window;
    if (w == null) return;
    w.minimumSize = _shape.minimum.toNative();
    w.maximumSize = (none ? Size.zero : _shape.maximum).toNative();
    w.isMaximizable = _shape == WindowShape.full;
  }

  /// A small always-on-top window (a call while working in another program) or
  /// back to the previous size and place.
  void setMini(bool on) {
    final w = _window;
    if (w == null || on == (_underMini != null)) return;
    if (on) {
      final under = (_shape, w.isAlwaysOnTop);
      reshape(WindowShape.mini, onTop: true);
      _underMini = under;
    } else {
      final (shape, onTop) = _underMini!;
      _underMini = null;
      reshape(shape, onTop: onTop);
    }
  }

  /// The main window in full screen (a stream) or back.
  void setFullScreen(bool on) {
    final w = _window;
    if (w == null || w.isFullScreen == on) return;
    if (on) _limit(none: true);
    w.isFullScreen = on;
    if (!on) _limit();
  }

  /// Quit completely (the "Quit" item in the tray).
  void quit() {
    _quitting = true;
    dispose();
    if (_window case final w?) unawaited(closeWindow(w));
  }

  void dispose() {
    _tray?.setVisible(false);
    _tray?.dispose();
    _tray = null;
    _menu?.dispose();
    _menu = null;
    for (final (i, _) in _items) {
      i.dispose();
    }
    _items.clear();
  }
}

/// The autostart entry in the system: the app with the switch [hiddenArg].
void _applyAutostart(bool on) {
  if (!LaunchAtLogin.isSupported()) return;
  final login = LaunchAtLogin.createWithIdAndDisplayName('koksha', 'Koksha');
  if (login == null) return;
  try {
    login.setProgram(Platform.resolvedExecutable, const [hiddenArg]);
    if (login.isEnabled != on) on ? login.enable() : login.disable();
  } finally {
    login.dispose();
  }
}

/// Window and tray (`null` outside computers). Turned on once at startup (see
/// `SystemServices`); follows the autostart setting.
final desktopShellProvider = Provider<DesktopShell?>((ref) {
  if (!isDesktop) return null;
  final shell = DesktopShell(
    closeToTray: () => ref.read(settingsProvider.notifier).valueOf(closeToTraySetting),
    texts: () => ref.read(l10nProvider),
    onUpdate: ref.read(updaterProvider).supported ? () => ref.read(updateProvider.notifier).check(ask: true) : null,
  )..start();
  ref.onDispose(shell.dispose);

  void applyAutostart() {
    try {
      _applyAutostart(ref.read(settingsProvider.notifier).valueOf(autostartSetting));
    } catch (_) {
      // The system did not let us write autostart: the setting stays as it was.
    }
  }

  applyAutostart();
  ref.listen(settingsProvider, (_, _) => applyAutostart());
  ref.listen(l10nProvider, (_, _) => shell.relabel());
  return shell;
});
