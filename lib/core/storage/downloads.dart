// Where files are saved for the person. A computer: "Downloads/KokshaDownloads",
// with folders for call recordings and the cache inside. A phone: "Koksha" in
// the downloads of the phone, and pictures and videos where the gallery looks.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../platform.dart';

/// A name without characters the system does not allow (and without foreign
/// paths).
String safeFileName(String name) => name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

// Answered by `FileOpener.kt`; an old Android has no such folders.
const _phone = MethodChannel('koksha/open');

/// What the system lets an app put among pictures, by the end of the name.
final _forGallery = RegExp(r'\.(jpe?g|png|gif|webp|hei[cf]|bmp|mp4|webm|mkv|mov|3gp|avi)$', caseSensitive: false);

Future<Directory?> _phoneDir(String kind) async {
  if (!isAndroid) return null;
  final path = (await _phone.invokeMapMethod<String, String>('folders'))?[kind];
  return path == null ? null : Directory('$path/Koksha');
}

/// The folder for saved files or a folder [inside] it; created if missing.
Future<Directory> downloadsDir([String? inside]) async {
  final own = await _phoneDir('files');
  final base = own == null ? await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory() : null;
  final path = own?.path ?? [base!.path, 'KokshaDownloads'].join(Platform.pathSeparator);
  return Directory([path, ?inside].join(Platform.pathSeparator)).create(recursive: true);
}

/// A free name among saved files (with a number if taken).
Future<File> freeDownload(String original) async {
  final name = safeFileName(original);
  final gallery = _forGallery.hasMatch(name) ? await _phoneDir('pictures') : null;
  final dir = await gallery?.create(recursive: true) ?? await downloadsDir();
  var dest = File('${dir.path}${Platform.pathSeparator}$name');
  for (var i = 1; dest.existsSync(); i++) {
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    dest = File('${dir.path}${Platform.pathSeparator}$stem ($i)$ext');
  }
  return dest;
}

/// Show the file in its folder (on Windows already selected).
Future<void> revealFile(String path) async {
  try {
    if (isWindows) {
      await Process.start('explorer.exe', ['/select,', path], mode: ProcessStartMode.detached);
    } else {
      await openFolder(File(path).parent.path);
    }
  } on ProcessException {
    // No file manager: the person opens the folder by hand.
  }
}

/// Open the folder in the system file manager.
Future<void> openFolder(String path) async {
  if (!isDesktop) return;
  final program = isWindows ? 'explorer.exe' : (Platform.isMacOS ? 'open' : 'xdg-open');
  try {
    await Process.start(program, [path], mode: ProcessStartMode.detached);
  } on ProcessException {
    // No file manager: the person opens the folder by hand.
  }
}
