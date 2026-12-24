import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The name and the full address as one block. A press copies the address, and
/// its line says so for a moment.
class AddressText extends StatefulWidget {
  const AddressText(this.address, {super.key, this.name, this.style = AppTextStyle.muted});

  final String address;

  /// The name above the address.
  final AppText? name;

  /// How the address looks.
  final AppTextStyle style;

  @override
  State<AddressText> createState() => _AddressTextState();
}

class _AddressTextState extends State<AddressText> {
  static const _shown = Duration(milliseconds: 1500);
  Timer? _copied;

  @override
  void dispose() {
    _copied?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.address));
    if (!mounted) return;
    _copied?.cancel();
    setState(() => _copied = Timer(_shown, () => setState(() => _copied = null)));
  }

  @override
  Widget build(BuildContext context) => AppPressable(
    onPressed: _copy,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?widget.name,
        AppText(_copied == null ? widget.address : L10n.of(context).addressCopied, style: widget.style, maxLines: 1),
      ],
    ),
  );
}
