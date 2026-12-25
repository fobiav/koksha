// Pictures for the system (PNG): the unread number on the taskbar, the tray
// icon with a dot and a green frame, a round avatar for a notification.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

const _red = Color(0xFFED4245);
const _green = Color(0xFF23A55A);
const _dark = Color(0xFF1E1B45);
const _white = Color(0xFFFFFFFF);

Future<Uint8List> _png(int size, void Function(Canvas canvas, double s) paint) async {
  final rec = ui.PictureRecorder();
  paint(Canvas(rec), size.toDouble());
  final image = await rec.endRecording().toImage(size, size);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

void _letters(Canvas canvas, String text, double size, Offset center) {
  final p = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: _white, fontSize: size, fontWeight: FontWeight.w700, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(canvas, center - Offset(p.width / 2, p.height / 2));
  p.dispose();
}

/// A red circle with a number; more than 99 is "99+".
Future<Uint8List> unreadBadgePng(int count) => _png(32, (canvas, s) {
  final text = count > 99 ? '99+' : '$count';
  canvas.drawCircle(Offset(s / 2, s / 2), s / 2, Paint()..color = _red);
  _letters(canvas, text, s * (text.length > 2 ? 0.46 : (text.length > 1 ? 0.6 : 0.75)), Offset(s / 2, s / 2));
});

/// A microphone over the whole picture: small icons are shown at 16 pixels. Off,
/// it is crossed out.
void _mic(Canvas canvas, double s, {required bool on}) {
  Paint line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = s * w;
  final back = on ? _green : _dark;
  canvas
    ..drawCircle(Offset(s / 2, s / 2), s / 2, Paint()..color = back)
    ..drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.37, s * 0.13, s * 0.26, s * 0.43), Radius.circular(s * 0.13)),
      Paint()..color = _white,
    )
    ..drawArc(Rect.fromCircle(center: Offset(s / 2, s * 0.45), radius: s * 0.24), 0.1, 2.94, false, line(_white, 0.075))
    ..drawLine(Offset(s / 2, s * 0.7), Offset(s / 2, s * 0.85), line(_white, 0.08));
  if (on) return;
  final from = Offset(s * 0.22, s * 0.2), to = Offset(s * 0.78, s * 0.8);
  canvas
    ..drawLine(from, to, line(back, 0.26))
    ..drawLine(from, to, line(_red, 0.13));
}

/// A red dot in the corner; its white rim is visible on any icon.
void _dot(Canvas canvas, double s) {
  final r = s * 0.2;
  final at = Offset(s - r, s - r);
  canvas
    ..drawCircle(at, r, Paint()..color = _white)
    ..drawCircle(at, r * 0.82, Paint()..color = _red);
}

/// The taskbar in a call: the microphone, [dot] for unread messages.
Future<Uint8List> callBadgePng({required bool mic, required bool dot}) => _png(32, (canvas, s) {
  _mic(canvas, s, on: mic);
  if (dot) _dot(canvas, s);
});

/// The dark back of the icon becomes [color], the white letter stays white.
ColorFilter _tinted(Color color) {
  // The back is violet: its red tells it from the letter best, 0.1…0.3 against 1.
  const dark = 0.3;
  List<double> row(double to) => [(1 - to) / (1 - dark), 0, 0, 0, 255 * (to - (1 - to) * dark / (1 - dark))];
  return ColorFilter.matrix([...row(color.r), ...row(color.g), ...row(color.b), 0, 0, 0, 1, 0]);
}

/// Tray icon: [talking] is a green frame, [dot] a red dot in the corner, [muted]
/// a crossed-out microphone. [tint] takes the place of the usual dark back of the icon.
Future<Uint8List> trayPng({required bool talking, required bool dot, bool muted = false, Color? tint}) async {
  final data = await rootBundle.load('assets/tray/tray_64.png');
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final icon = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    return await _png(64, (canvas, s) {
      final all = Rect.fromLTWH(0, 0, s, s);
      final from = Rect.fromLTWH(0, 0, icon.width.toDouble(), icon.height.toDouble());
      final inner = talking ? all.deflate(s * 0.1) : all;
      canvas.drawImageRect(
        icon,
        from,
        inner,
        Paint()
          ..filterQuality = FilterQuality.high
          ..colorFilter = tint == null ? null : _tinted(tint),
      );
      if (muted) _mic(canvas, s, on: false);
      if (talking) {
        final w = s * 0.12;
        canvas.drawCircle(
          all.center,
          s / 2 - w / 2,
          Paint()
            ..color = _green
            ..style = PaintingStyle.stroke
            ..strokeWidth = w,
        );
      }
      if (dot) _dot(canvas, s);
    });
  } finally {
    icon.dispose();
  }
}

/// A round avatar: the picture [image] (file bytes) or a letter on [color].
Future<Uint8List> avatarPng({required String name, required Color color, Uint8List? image}) async {
  ui.Image? picture;
  if (image != null) {
    try {
      final codec = await ui.instantiateImageCodec(image);
      picture = (await codec.getNextFrame()).image;
      codec.dispose();
    } catch (_) {
      // The picture did not open: draw a letter.
    }
  }
  try {
    return await _png(128, (canvas, s) {
      final all = Rect.fromLTWH(0, 0, s, s);
      canvas.clipPath(Path()..addOval(all));
      if (picture case final p?) {
        final side = p.width < p.height ? p.width.toDouble() : p.height.toDouble();
        final from = Rect.fromCenter(center: Offset(p.width / 2, p.height / 2), width: side, height: side);
        canvas.drawImageRect(p, from, all, Paint()..filterQuality = FilterQuality.medium);
      } else {
        canvas.drawRect(all, Paint()..color = color);
        final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
        _letters(canvas, letter, s * 0.47, all.center);
      }
    });
  } finally {
    picture?.dispose();
  }
}
