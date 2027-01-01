// Which streams go directly: people of a small chat know each other, so there it is so from the
// beginning; in the others a person has to agree, because the participants learn the IP address of
// each other.

import '../../messaging/messaging.dart';
import '../../settings/setting.dart';
import '../../settings/settings_registry.dart';

/// Voices of direct chats go past the call server too (spec 07 §7.8). Prepared and switched off: a
/// build for a trial turns it on with `--dart-define=KOKSHA_DIRECT_VOICES=true`.
const directVoices = bool.fromEnvironment('KOKSHA_DIRECT_VOICES');

/// Whether voices of this room may go directly.
bool directVoicesOf(RoomItem? room, {bool enabled = directVoices}) => enabled && room?.kind == RoomKind.dm;

/// Groups of so many people are small.
const directSmallGroup = 5;

bool directSmall(RoomItem? room) => switch (room?.kind) {
  RoomKind.dm => true,
  RoomKind.group => room!.memberCount <= directSmallGroup,
  _ => false,
};

/// The choice for calls of this room.
ToggleSetting directSettingOf(RoomItem? room) => directSmall(room) ? directStreamsSetting : directStreamsBigSetting;
