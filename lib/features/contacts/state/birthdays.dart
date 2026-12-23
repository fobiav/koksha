// Which contacts have a birthday today.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import 'contacts_state.dart';

class BirthdaysToday extends Notifier<List<Person>> {
  static const _key = 'birthdays.shown';

  @override
  List<Person> build() => [
    for (final p in ref.watch(contactsProvider).value?.contacts ?? const <Person>[])
      if (isBirthdayToday(p.birthday)) p,
  ];

  /// Names not yet mentioned today; they are not repeated later.
  List<String> takeNew(List<Person> people) {
    final c = ref.read(clientProvider);
    if (c == null || people.isEmpty) return const [];
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final saved = (c.localValue(key: _key) ?? '').split('\n');
    final shown = saved.first == today ? saved.skip(1).toSet() : <String>{};
    final fresh = [
      for (final p in people)
        if (!shown.contains(p.address)) p,
    ];
    if (fresh.isEmpty) return const [];
    c.setLocalValue(key: _key, value: [today, ...shown, for (final p in fresh) p.address].join('\n'));
    return [for (final p in fresh) p.displayName];
  }
}

final birthdaysTodayProvider = NotifierProvider<BirthdaysToday, List<Person>>(BirthdaysToday.new);
