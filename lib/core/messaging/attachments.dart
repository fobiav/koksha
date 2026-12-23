// An attachment as a string, to refer to an uploaded file from call data.

import 'dart:convert';

import '../rust/bridge/client/types.dart';

String encodeAttachment(Attachment a) => jsonEncode({
  'uri': a.uri,
  'name': a.name,
  'mime': a.mime,
  'size': a.size.toInt(),
  'key': a.key,
  'sha256': a.sha256,
});

/// `null` if the string is damaged.
Attachment? decodeAttachment(String raw) {
  try {
    final j = jsonDecode(raw) as Map<String, Object?>;
    return Attachment(
      uri: j['uri']! as String,
      name: j['name']! as String,
      mime: j['mime']! as String,
      size: BigInt.from(j['size']! as int),
      key: j['key']! as String,
      sha256: j['sha256']! as String,
    );
  } catch (_) {
    return null;
  }
}
