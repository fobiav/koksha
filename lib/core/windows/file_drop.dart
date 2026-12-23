// Files dropped with the mouse from a folder into the app window.

import 'package:flutter/widgets.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show DropRegion;

import '../../ui/kit/kit.dart' show AppDropHint;
import '../platform.dart';
import 'native_windows.dart';

/// Accepts files over [child]: while they are dragged, a hint is shown on top.
class FileDropArea extends StatefulWidget {
  const FileDropArea({super.key, required this.hint, required this.onFiles, required this.child});

  final String hint;

  /// `null`: not accepting now.
  final ValueChanged<List<String>>? onFiles;
  final Widget child;

  @override
  State<FileDropArea> createState() => _FileDropAreaState();
}

class _FileDropAreaState extends State<FileDropArea> {
  bool _over = false;

  /// A dialog is open on top: the files are not for it.
  bool get _ready => widget.onFiles != null && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  Widget build(BuildContext context) {
    final body = Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_over) Positioned.fill(child: AppDropHint(widget.hint)),
      ],
    );
    if (!isWindows || !nativeWindowsEnabled) return body;
    return DropRegion(
      window: nativeWindowAt(context),
      onDragEntered: (_) => setState(() => _over = _ready),
      onDragExited: () => setState(() => _over = false),
      onDropped: (d) {
        setState(() => _over = false);
        if (d.filePaths.isNotEmpty && _ready) widget.onFiles?.call(d.filePaths);
      },
      child: body,
    );
  }
}
