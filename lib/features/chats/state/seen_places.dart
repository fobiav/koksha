import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What plays and is seen where it is shown (a video message, a YouTube clip),
/// by the places that show it; seen nowhere, it goes on in the corner.
class SeenPlaces extends Notifier<Map<Object, Object>> {
  @override
  Map<Object, Object> build() => const {};

  void set(Object item, Object place, {required bool seen}) {
    // A message may go after the whole app.
    if (!ref.mounted || seen == (state[place] == item)) return;
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (key != place) key: value,
      if (seen) place: item,
    };
  }
}

final seenPlacesProvider = NotifierProvider<SeenPlaces, Map<Object, Object>>(SeenPlaces.new);
