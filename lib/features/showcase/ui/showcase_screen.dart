import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/themes.dart';
import '../../../ui/theme/tokens.dart';

/// Showcase: every component of `ui/kit` in all themes side by side. It shows
/// that a new element looks like the rest and follows the theme.
class ShowcaseScreen extends StatelessWidget {
  const ShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppScaffold(
      title: l.showcaseTitle,
      maxWidth: 1200,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.showcaseIntro),
          const AppGap.l(),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final id in AppThemeId.values)
                SizedBox(
                  width: 360,
                  child: Theme(data: buildThemeData(tokensFor(id)), child: const _Sample()),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.title(l.appName),
          AppText.heading(l.showcaseSample),
          AppText(l.showcaseSample),
          AppText.muted(l.showcaseSample),
          AppText.caption(l.showcaseSample),
          const AppGap.m(),
          AppButtons(
            children: [
              AppButton(label: l.showcasePrimary, variant: AppButtonVariant.primary, onPressed: () {}),
              AppButton(label: l.showcaseSecondary, icon: AppIcons.add, onPressed: () {}),
              AppButton(label: l.showcaseDanger, variant: AppButtonVariant.danger, onPressed: () {}),
              AppButton(label: l.showcaseGhost, variant: AppButtonVariant.ghost, onPressed: () {}),
              AppButton(label: l.showcaseBusy, busy: true, onPressed: () {}),
              AppButton(label: l.showcaseDisabled, onPressed: null),
            ],
          ),
          const AppGap.m(),
          Row(
            children: [
              AppIconButton(icon: AppIcons.search, tooltip: l.showcaseSample, onPressed: () {}),
              AppIconButton(icon: AppIcons.settings, tooltip: l.showcaseSample, active: true, onPressed: () {}),
              AppIconButton(icon: AppIcons.close, tooltip: l.showcaseSample, onPressed: null),
            ],
          ),
          const AppGap.m(),
          AppTextField(label: l.authUsername, hint: l.authUsernameHint),
          const AppGap.s(),
          AppTextField(hint: l.authServerHint, error: l.showcaseFieldError),
          const AppGap.s(),
          AppTextField(label: l.authPassword, password: true, helper: l.authPasswordWarning),
          const AppGap.m(),
          AppSegmented<int>(
            segments: [AppSegment(0, l.themeDark), AppSegment(1, l.themeNight), AppSegment(2, l.themeLight)],
            value: 0,
            onChanged: (_) {},
          ),
          const AppGap.m(),
          AppStatus(tone: AppStatusTone.success, text: l.showcaseSample),
          const AppGap.xs(),
          AppStatus(tone: AppStatusTone.warning, text: l.showcaseSample),
          const AppGap.xs(),
          AppStatus(tone: AppStatusTone.danger, text: l.errorNetwork),
          const AppGap.m(),
          AppSettingRow(
            title: l.settingTheme,
            description: l.settingThemeDescription,
            control: AppIconButton(icon: AppIcons.settings, tooltip: l.settingTheme, onPressed: () {}),
          ),
          const AppDivider(),
          const AppGap.m(),
          AppListTile(
            leading: AppAvatar(name: l.showcaseSample, seed: 'a'),
            title: l.showcaseSample,
            subtitle: l.chatEmpty,
            trailing: const AppBadge(count: 3),
            selected: true,
            onTap: () {},
          ),
          const AppGap.s(),
          AppBubble(mine: false, child: AppBubbleText(l.showcaseSample)),
          const AppGap.xs(),
          Align(
            alignment: Alignment.centerRight,
            child: AppBubble(mine: true, child: AppBubbleText(l.showcaseSample)),
          ),
          const AppGap.s(),
          Wrap(
            spacing: 4,
            children: [
              AppChip(label: '👍 2', selected: true, onTap: () {}),
              AppChip(label: '🔥 1', onTap: () {}),
              const AppSpinner(size: 16),
            ],
          ),
          AppCheckbox(value: true, onChanged: (_) {}, label: l.showcaseSample),
          AppSettingRow(
            title: l.showcaseSample,
            control: AppSwitch(value: true, onChanged: (_) {}),
          ),
          const AppGap.s(),
          Row(
            children: [
              AppRoundButton(icon: AppIcons.mic, tooltip: l.showcaseSample, onPressed: () {}),
              const AppGap.s(),
              AppRoundButton(
                icon: AppIcons.call,
                tooltip: l.showcaseSample,
                tone: AppRoundTone.success,
                onPressed: () {},
              ),
              const AppGap.s(),
              AppRoundButton(
                icon: AppIcons.callEnd,
                tooltip: l.showcaseSample,
                tone: AppRoundTone.danger,
                onPressed: () {},
              ),
            ],
          ),
          const AppGap.s(),
          SizedBox(
            width: 240,
            height: 135,
            child: AppVideoTile(name: l.showcaseSample, seed: 'showcase', speaking: true, muted: true),
          ),
          const AppGap.s(),
          Wrap(
            spacing: context.tokens.space.s,
            runSpacing: context.tokens.space.s,
            children: [
              SizedBox(
                width: 140,
                child: AppPreviewTile(label: l.showcaseSample, selected: true, onTap: () {}),
              ),
              SizedBox(
                width: 140,
                child: AppPreviewTile(label: l.showcaseSample, icon: AppIcons.window, selected: false, onTap: () {}),
              ),
            ],
          ),
          const AppGap.s(),
          AppAudioPlayer(
            title: l.showcaseSample,
            playing: false,
            position: const Duration(seconds: 12),
            duration: const Duration(minutes: 1, seconds: 5),
            onToggle: () {},
            onSeek: (_) {},
            playTooltip: l.audioPlay,
            pauseTooltip: l.audioPause,
          ),
          const AppGap.s(),
          AppText.section(l.showcaseSample),
          AppSelect<int>(value: 1, options: [(1, l.showcaseSample), (2, l.showcaseTitle)], onChanged: (_) {}),
          AppCheckbox(value: true, onChanged: (_) {}, label: l.showcaseSample, description: l.showcaseIntro),
          SizedBox(
            width: 160,
            child: AppThemeCard(label: l.showcaseSample, colors: context.tokens.colors, selected: true, onTap: () {}),
          ),
          const AppGap.s(),
          AppVoicePanel(
            status: l.voiceConnected,
            place: l.showcaseSample,
            connected: true,
            onOpen: () {},
            leaveTooltip: l.callHangUp,
            onLeave: () {},
            actions: [AppVoiceAction(icon: AppIcons.camera, tooltip: l.callCameraOn, onPressed: () {})],
          ),
          AppMemberRow(
            avatar: AppAvatar(name: l.showcaseSample, seed: 'm', size: 32),
            name: l.showcaseSample,
            owner: true,
            onTap: () {},
          ),
          const AppGap.s(),
          AppAvatar(name: l.showcaseSample, seed: 'p', presence: AppPresenceDot.online),
          AppAvatar(name: l.showcaseSample, seed: 'p', presence: AppPresenceDot.online, phone: true),
        ],
      ),
    );
  }
}
