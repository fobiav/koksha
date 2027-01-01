import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/security_repository.dart';
import '../state/security_state.dart';

/// Where the account is open: the devices and logging out on them.
class DevicesSection extends ConsumerWidget {
  const DevicesSection({super.key, required this.address});

  final String address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final devices = ref.watch(devicesProvider);
    final list = devices.value ?? const <DeviceSession>[];
    final others = [
      for (final d in list)
        if (!d.current) d,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.heading(l.devicesTitle),
        const AppGap.xs(),
        AppText.muted(l.devicesHint(address)),
        const AppGap.s(),
        if (devices.hasError)
          AppStatus(tone: AppStatusTone.danger, text: describeError(devices.error!, l))
        else if (!devices.hasValue)
          const Center(child: AppSpinner()),
        for (final d in list)
          AppListTile(
            leading: AppAvatar.plain(_isPhone(d.name) ? AppIcons.smartphone : AppIcons.monitor),
            title: d.name,
            subtitle: d.current
                ? l.devicesThis
                : isDeviceOnline(d)
                ? l.presenceOnline
                : l.deviceLastSeen(formatLastSeen(d.lastSeen.toInt(), l)),
            online: d.current || isDeviceOnline(d),
            trailing: d.current
                ? null
                : AppButton(
                    label: l.settingsLogout,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _end(context, ref, l.devicesEndTitle, l.devicesEndText(d.name), [d]),
                  ),
          ),
        if (devices.hasValue && others.isEmpty) AppText.muted(l.devicesAlone),
        if (others.length > 1) ...[
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: l.devicesEndAll,
              variant: AppButtonVariant.danger,
              onPressed: () => _end(context, ref, l.devicesEndAllTitle, l.devicesEndAllText, others),
            ),
          ),
        ],
      ],
    );
  }
}

/// The device says only which system it runs on.
bool _isPhone(String name) => name == 'Android' || name == 'iOS';

Future<void> _end(BuildContext context, WidgetRef ref, String title, String text, List<DeviceSession> devices) async {
  final l = L10n.of(context);
  final ok = await showAppDialog<bool>(
    context,
    title: title,
    content: (_) => AppText(text),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(
        label: l.settingsLogout,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref.read(securityControllerProvider).endDevices(devices);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
