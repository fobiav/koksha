import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/speech.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// What is said in a voice or a video message, watched by who builds it.
AppVoiceWords voiceWords(BuildContext context, WidgetRef ref, Attachment a) {
  final l = L10n.of(context);
  final text = ref.watch(voiceTextProvider(a));
  final model = ref.watch(speechProvider);
  if (watchSetting(ref, showVoiceTextSetting)) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) ref.read(voiceTextProvider(a).notifier).showAtOnce();
    });
  }
  final size = ref.read(speechCoreProvider).size;
  return AppVoiceWords(
    label: text.shown ? l.voiceTextHide : l.voiceTextShow,
    onPressed: text.busy ? null : () => _toggle(context, ref, a),
    loading: switch (model.done) {
      final done? when text.busy => (done / size, l.speechDownloading(formatSize(done, l), formatSize(size, l))),
      _ => null,
    },
    reading: text.busy ? l.voiceTextReading : null,
    text: !text.shown
        ? null
        : text.text!.isEmpty
        ? l.voiceTextNone
        : text.text,
  );
}

Future<void> _toggle(BuildContext context, WidgetRef ref, Attachment a) async {
  try {
    await ref.read(voiceTextProvider(a).notifier).toggle();
  } on CoreError catch (e) {
    if (!context.mounted) return;
    if (e.kind != CoreErrorKind.network) return showError(context, e);
    showAppToast(context, L10n.of(context).speechDownloadFailed, tone: AppStatusTone.danger);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
