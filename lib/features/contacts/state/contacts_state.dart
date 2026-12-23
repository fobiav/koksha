// State of the "Contacts" section: contacts, requests, blocked people.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';

class ContactsController extends AsyncNotifier<ContactsView> {
  @override
  Future<ContactsView> build() async {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.contacts, (_) => reload());
    if (c == null) return const ContactsView(contacts: [], incoming: [], outgoing: [], blocked: []);
    return c.contacts();
  }

  Future<void> reload() async {
    final c = ref.read(clientProvider);
    if (c == null) return;
    final next = await AsyncValue.guard(c.contacts);
    // An update error does not erase the list already shown.
    if (next is AsyncData<ContactsView> || state.value == null) state = next;
  }
}

final contactsProvider = AsyncNotifierProvider<ContactsController, ContactsView>(ContactsController.new);

/// Number of incoming requests, for the badge in the side panel.
final incomingCountProvider = Provider<int>((ref) => ref.watch(contactsProvider).value?.incoming.length ?? 0);
