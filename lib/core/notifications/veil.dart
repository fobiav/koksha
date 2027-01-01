// What of notifications is hidden, and from whom.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../calls/calls.dart';
import '../platform.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../windows/native_windows.dart';

/// Which notifications are seen in my stream and have to be hidden there: those of the system and in
/// the corner of the screen ([screen]), the cards in the main window ([app]).
typedef WatchedNotices = ({bool screen, bool app});

final watchedNoticesProvider = Provider<WatchedNotices>((ref) {
  ref.watch(activeCallProvider);
  final source = ref.read(activeCallProvider.notifier).sharedSource;
  if (source == null || !readSetting(ref, notifyHideFromViewersSetting)) return (screen: false, app: false);
  return (screen: !source.window, app: !source.window || mayBeMainWindow(source.id));
});

/// What the system shows in a notification: it has no way to hide a part of it, so the hidden is not
/// told to it.
final systemNotifyHideProvider = Provider<NotifyHide>(
  (ref) => ref.watch(watchedNoticesProvider).screen ? NotifyHide.all : readSetting(ref, notifyHideSetting),
);

/// Whether the system keeps the window of the notifications out of a stream; then the viewers are
/// shown another one.
final popupsKeptFromShareProvider = Provider<bool>((ref) => isWindows);
