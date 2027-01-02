import 'package:flutter/widgets.dart';

/// A picture sent by a person: a sticker or a GIF moves even where the system
/// has turned animations off. That setting is about the interface, and without
/// motion such a picture is not what was sent.
class AppMoving extends StatelessWidget {
  const AppMoving({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: false), child: child);
}
