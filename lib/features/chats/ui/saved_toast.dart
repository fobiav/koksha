import 'package:flutter/widgets.dart';

import '../../../core/platform.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// "Saved": a press opens the folder with the file.
void showSavedToast(BuildContext context, String path, {String? text}) => showAppToast(
  context,
  text ?? L10n.of(context).fileSaved(path),
  tone: AppStatusTone.success,
  onTap: isDesktop ? () => revealFile(path) : null,
);
