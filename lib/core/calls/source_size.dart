// The size of a shared window: a browser that opens a video on the full screen
// changes it at once, and the stream has to be scaled anew before viewers see it.

import 'dart:async';
import 'dart:ui';

class SourceSize {
  SourceSize(this._read, this._changed) : _size = _read() {
    // Where the system does not tell the size, the frames sent tell it later.
    if (_size != null) _timer = Timer.periodic(step, (_) => _look());
  }

  /// Shorter than the time a frame takes to reach a viewer.
  static const step = Duration(milliseconds: 50);

  /// A window that is being minimised or is in the middle of an animation.
  static const _smallest = 64.0;

  final Size? Function() _read;
  final void Function(Size size) _changed;
  Size? _size;
  Timer? _timer;

  void _look() {
    final now = _read();
    if (now == null || now == _size || now.shortestSide < _smallest) return;
    _size = now;
    _changed(now);
  }

  void stop() => _timer?.cancel();
}
