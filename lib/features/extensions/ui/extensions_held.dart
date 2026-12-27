import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Extensions wait after a failed start of the app: why nothing works though it is turned on, and the
/// button that starts them. Nothing while they run.
class ExtensionsHeld extends ConsumerWidget {
  const ExtensionsHeld({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(extensionsProvider.select((s) => s.held))) return const SizedBox.shrink();
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppStatus(tone: AppStatusTone.warning, text: l.extHeld),
        const AppGap.s(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l.extHeldRelease,
            onPressed: () {
              try {
                ref.read(extensionsProvider.notifier).release();
              } catch (e) {
                showError(context, e);
              }
            },
          ),
        ),
        const AppGap.m(),
      ],
    );
  }
}
