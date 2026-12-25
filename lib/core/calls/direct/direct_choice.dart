// Which streams go directly: people of a small chat know each other, so there it is so from the
// beginning; in the others a person has to agree, because the participants learn the IP address of
// each other.

import '../../messaging/messaging.dart';
import '../../settings/setting.dart';
import '../../settings/settings_registry.dart';

/// Groups of so many people are small.
const directSmallGroup = 5;

bool directSmall(RoomItem? room) => switch (room?.kind) {
  RoomKind.dm => true,
  RoomKind.group => room!.memberCount <= directSmallGroup,
  _ => false,
};

/// The choice for calls of this room.
ToggleSetting directSettingOf(RoomItem? room) => directSmall(room) ? directStreamsSetting : directStreamsBigSetting;
