import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/phone_camera.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Lenses and "front or back" of the own camera on a phone.
class PhoneCameraBar extends ConsumerWidget {
  const PhoneCameraBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final camera = ref.watch(phoneCameraProvider);
    if (camera == null) return const SizedBox.shrink();
    final ctl = ref.read(phoneCameraProvider.notifier);
    return AppZoomBar(
      zoom: camera.zoom,
      stops: camera.stops,
      current: stopAt(camera.stops, camera.zoom),
      onZoom: ctl.zoom,
      onFlip: camera.canFlip ? ctl.flip : null,
      flipTooltip: L10n.of(context).cameraFlip,
    );
  }
}

/// Two fingers on the own picture change the zoom, through all the lenses.
class PhoneCameraPinch extends ConsumerStatefulWidget {
  const PhoneCameraPinch({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PhoneCameraPinch> createState() => _PhoneCameraPinchState();
}

class _PhoneCameraPinchState extends ConsumerState<PhoneCameraPinch> {
  final _fingers = <int, Offset>{};

  /// The zoom and the distance between the fingers when the second one came.
  ({double zoom, double distance})? _start;

  double? get _distance {
    if (_fingers.length != 2) return null;
    final [a, b] = _fingers.values.toList();
    return (a - b).distance;
  }

  void _changed() {
    final d = _distance;
    final zoom = ref.read(phoneCameraProvider)?.zoom;
    _start = d == null || d < 1 || zoom == null ? null : (zoom: zoom, distance: d);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      _fingers[e.pointer] = e.localPosition;
      _changed();
    },
    onPointerMove: (e) {
      _fingers[e.pointer] = e.localPosition;
      if ((_start, _distance) case (final start?, final d?)) {
        unawaited(ref.read(phoneCameraProvider.notifier).zoom(start.zoom * d / start.distance));
      }
    },
    onPointerUp: (e) {
      _fingers.remove(e.pointer);
      _changed();
    },
    onPointerCancel: (e) {
      _fingers.remove(e.pointer);
      _changed();
    },
    child: widget.child,
  );
}
