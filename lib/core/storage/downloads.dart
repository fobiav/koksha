// Where files are saved for the person: "Downloads/KokshaDownloads", with
// folders for call recordings and (on a computer) the cache inside.

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../platform.dart';

/// A name without characters the system does not allow (and without foreign
/// paths).
String safeFileName(String name) => name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

/// The folder for saved files or a folder [inside] it; created if missing.
Future<Directory> downloadsDir([String? inside]) async {
  final base = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  return Directory([base.path, 'KokshaDownloads', ?inside].join(Platform.pathSeparator)).create(recursive: true);
}

/// A free name among saved files (with a number if taken).
Future<File> freeDownload(String original) async {
  final name = safeFileName(original);
  final dir = await downloadsDir();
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
