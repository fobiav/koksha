// Encryption of call data (drawings and so on) with the call key: the LiveKit
// server passes it on but cannot read it. The core encrypts; tests use a fake.

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../rust/bridge/api/client.dart' as bridge;

abstract interface class CallCipher {
  Uint8List seal(Uint8List key, Uint8List plain);

  /// Throws if the data was not encrypted with this key.
  Uint8List open(Uint8List key, Uint8List data);

  /// Five emoji from the key: the same for everyone in the call.
  List<String> code(Uint8List key);
}

class RustCallCipher implements CallCipher {
  const RustCallCipher();

  @override
  Uint8List seal(Uint8List key, Uint8List plain) => bridge.sealCallData(key: key, plain: plain);

  @override
  Uint8List open(Uint8List key, Uint8List data) => bridge.openCallData(key: key, data: data);

  @override
  List<String> code(Uint8List key) => bridge.callCode(key: key);
}

final callCipherProvider = Provider<CallCipher>((ref) => const RustCallCipher());
