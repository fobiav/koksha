// Where and whose messages to look for in the search of all chats.

import '../../../core/messaging/messaging.dart';
import '../../../ui/kit/kit.dart';

/// All chats of one kind.
enum SearchKind { direct, groups, servers }

/// A kind of chats, one chat, or one server with all its channels.
sealed class SearchPlace {
  const SearchPlace();
}

class SearchKindPlace extends SearchPlace {
  const SearchKindPlace(this.kind);

  final SearchKind kind;

  @override
  bool operator ==(Object other) => other is SearchKindPlace && other.kind == kind;
  @override
  int get hashCode => kind.hashCode;
}

class SearchRoomPlace extends SearchPlace {
  const SearchRoomPlace(this.roomId, this.name, {this.server = false});

  final String roomId;
  final String name;
  final bool server;

  @override
  bool operator ==(Object other) => other is SearchRoomPlace && other.roomId == roomId;
  @override
  int get hashCode => roomId.hashCode;
}

typedef SearchSender = ({String address, String name});

/// What limits the search; `null` does not limit.
typedef SearchScope = ({SearchPlace? place, SearchSender? sender, AppDays? days});

const SearchScope everywhere = (place: null, sender: null, days: null);

/// The rooms of a place. Not for one chat: that one is searched with its whole history.
List<String>? roomsOf(SearchPlace? place, {required List<RoomItem> chats, required List<SpaceItem> spaces}) =>
    switch (place) {
      null => null,
      SearchKindPlace(kind: SearchKind.servers) => [
        for (final s in spaces)
          for (final c in s.channels) c.roomId,
      ],
      SearchKindPlace(:final kind) => [
        for (final r in chats)
          if (r.kind == (kind == SearchKind.direct ? RoomKind.dm : RoomKind.group)) r.roomId,
      ],
      SearchRoomPlace(:final roomId) => [
        for (final s in spaces)
          if (s.space.roomId == roomId)
            for (final c in s.channels) c.roomId,
      ],
    };
