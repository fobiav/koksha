import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/seen_places.dart';

/// The place where [item] plays: while any of it is in sight, there is nothing
/// in the corner.
class PlayingPlace extends ConsumerStatefulWidget {
  const PlayingPlace({super.key, required this.item, required this.beat, required this.child});

  final Object item;

  /// `null`: it does not play. Another value from time to time while it does: the
  /// place may move without a scroll, with new messages and with the window.
  final Object? beat;
  final Widget child;

  @override
  ConsumerState<PlayingPlace> createState() => _PlayingPlaceState();
}

class _PlayingPlaceState extends ConsumerState<PlayingPlace> {
  late final SeenPlaces _seen;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    _seen = ref.read(seenPlacesProvider.notifier);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_look);
    _scroll = scroll?..addListener(_look);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_look);
    final item = widget.item;
    // The tree is locked now.
    scheduleMicrotask(() => _seen.set(item, this, seen: false));
    super.dispose();
  }

  void _look() {
    if (!mounted || widget.beat == null) return;
    final box = context.findRenderObject();
    final view = box == null ? null : RenderAbstractViewport.maybeOf(box);
    if (box is! RenderBox || view is! RenderBox || !box.attached) return;
    final around = view as RenderBox;
    final place = box.localToGlobal(Offset.zero, ancestor: around) & box.size;
    _seen.set(widget.item, this, seen: (Offset.zero & around.size).overlaps(place));
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
    return widget.child;
  }
}
