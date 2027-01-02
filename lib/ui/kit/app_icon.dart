import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The app icon set: outlined (Lucide). Screens take icons only from here, so
/// replacing the set touches one file.
abstract final class AppIcons {
  static const IconData server = LucideIcons.server;
  static const IconData settings = LucideIcons.settings;
  static const IconData keyboard = LucideIcons.keyboard;
  static const IconData extension = LucideIcons.puzzle;
  static const IconData showcase = LucideIcons.layoutGrid;
  static const IconData check = LucideIcons.circleCheck;
  static const IconData error = LucideIcons.circleAlert;
  static const IconData warning = LucideIcons.triangleAlert;
  static const IconData add = LucideIcons.plus;
  static const IconData close = LucideIcons.x;
  static const IconData search = LucideIcons.search;
  static const IconData list = LucideIcons.list;
  static const IconData calendar = LucideIcons.calendar;
  static const IconData home = LucideIcons.messageSquare;
  static const IconData person = LucideIcons.user;
  static const IconData logout = LucideIcons.logOut;
  static const IconData edit = LucideIcons.pencil;
  static const IconData contacts = LucideIcons.users;
  static const IconData group = LucideIcons.users;
  static const IconData bookmark = LucideIcons.bookmark;
  static const IconData send = LucideIcons.send;
  static const IconData attach = LucideIcons.paperclip;
  static const IconData reply = LucideIcons.reply;
  static const IconData delete = LucideIcons.trash2;
  static const IconData copy = LucideIcons.copy;
  static const IconData power = LucideIcons.power;
  static const IconData save = LucideIcons.save;
  static const IconData emoji = LucideIcons.smile;
  static const IconData sticker = LucideIcons.sticker;
  static const IconData youtube = LucideIcons.play;
  static const IconData file = LucideIcons.file;
  static const IconData folder = LucideIcons.folderOpen;
  static const IconData download = LucideIcons.download;
  static const IconData back = LucideIcons.chevronLeft;
  static const IconData lock = LucideIcons.lock;
  static const IconData trust = LucideIcons.shieldCheck;
  static const IconData systemWindows = LucideIcons.shieldAlert;
  static const IconData favorite = LucideIcons.star;
  static const IconData retry = LucideIcons.refreshCw;
  static const IconData clock = LucideIcons.clock;
  static const IconData disappearing = LucideIcons.flame;
  static const IconData scheduleSend = LucideIcons.calendarClock;
  static const IconData block = LucideIcons.ban;
  static const IconData personAdd = LucideIcons.userPlus;
  static const IconData chat = LucideIcons.messageSquare;
  static const IconData more = LucideIcons.ellipsis;
  static const IconData exit = LucideIcons.logOut;
  static const IconData call = LucideIcons.phone;
  static const IconData callEnd = LucideIcons.phoneOff;
  static const IconData mic = LucideIcons.mic;
  static const IconData micOff = LucideIcons.micOff;

  /// Ours, as Lucide has none: `tool/icon_font.py`.
  static const IconData videoNote = IconData(0xe000, fontFamily: 'KokshaIcons');
  static const IconData photo = LucideIcons.camera;
  static const IconData camera = LucideIcons.video;
  static const IconData cameraOff = LucideIcons.videoOff;
  static const IconData cameraFlip = LucideIcons.switchCamera;
  static const IconData screenShare = LucideIcons.monitor;
  static const IconData screenStop = LucideIcons.monitorOff;
  static const IconData monitor = LucideIcons.monitor;
  static const IconData bug = LucideIcons.bug;
  static const IconData idea = LucideIcons.lightbulb;
  static const IconData smartphone = LucideIcons.smartphone;
  static const IconData window = LucideIcons.appWindow;
  static const IconData pending = LucideIcons.circle;
  static const IconData update = LucideIcons.download;
  static const IconData archive = LucideIcons.archive;
  static const IconData backup = LucideIcons.database;
  static const IconData key = LucideIcons.key;
  static const IconData forward = LucideIcons.forward;
  static const IconData select = LucideIcons.squareCheck;
  static const IconData selected = LucideIcons.circleCheck;
  static const IconData quote = LucideIcons.quote;
  static const IconData bold = LucideIcons.bold;
  static const IconData italic = LucideIcons.italic;
  static const IconData underline = LucideIcons.underline;
  static const IconData strike = LucideIcons.strikethrough;
  static const IconData code = LucideIcons.code;
  static const IconData spoiler = LucideIcons.eyeOff;
  static const IconData pin = LucideIcons.pin;
  static const IconData muted = LucideIcons.bellOff;
  static const IconData unmuted = LucideIcons.bell;
  static const IconData markUnread = LucideIcons.mailOpen;
  static const IconData markRead = LucideIcons.checkCheck;
  static const IconData note = LucideIcons.stickyNote;
  static const IconData sent = LucideIcons.check;
  static const IconData readByOthers = LucideIcons.checkCheck;
  static const IconData viewers = LucideIcons.eye;
  static const IconData showOnline = LucideIcons.eye;
  static const IconData hideOnline = LucideIcons.eyeOff;
  static const IconData play = LucideIcons.play;
  static const IconData pause = LucideIcons.pause;
  static const IconData prev = LucideIcons.chevronLeft;
  static const IconData next = LucideIcons.chevronRight;
  static const IconData trackPrevious = LucideIcons.skipBack;
  static const IconData trackNext = LucideIcons.skipForward;
  static const IconData openExternal = LucideIcons.externalLink;
  static const IconData video = LucideIcons.film;
  static const IconData spaces = LucideIcons.server;
  static const IconData channel = LucideIcons.hash;
  static const IconData voiceChannel = LucideIcons.volume2;
  static const IconData up = LucideIcons.arrowUp;
  static const IconData down = LucideIcons.arrowDown;
  static const IconData link = LucideIcons.link;
  static const IconData draw = LucideIcons.pencil;
  static const IconData board = LucideIcons.presentation;
  static const IconData windowMinimize = LucideIcons.minus;
  static const IconData windowMaximize = LucideIcons.square;
  static const IconData windowRestore = LucideIcons.copy;
  static const IconData brush = LucideIcons.brush;
  static const IconData moveObject = LucideIcons.move;
  static const IconData mouse = LucideIcons.mousePointer2;
  static const IconData vanish = LucideIcons.timer;
  static const IconData laser = LucideIcons.locateFixed;
  static const IconData curve = LucideIcons.spline;
  static const IconData poly = LucideIcons.waypoints;
  static const IconData textTool = LucideIcons.type;
  static const IconData image = LucideIcons.image;
  static const IconData sideBySide = LucideIcons.columns2;
  static const IconData collapse = LucideIcons.chevronUp;
  static const IconData marker = LucideIcons.highlighter;
  static const IconData line = LucideIcons.slash;
  static const IconData arrow = LucideIcons.moveUpRight;
  static const IconData rect = LucideIcons.square;
  static const IconData ellipse = LucideIcons.circle;
  static const IconData eraser = LucideIcons.eraser;
  static const IconData undo = LucideIcons.undo2;
  static const IconData grip = LucideIcons.gripVertical;
  static const IconData sliders = LucideIcons.slidersHorizontal;
  static const IconData record = LucideIcons.circleDot;
  static const IconData stop = LucideIcons.square;
  static const IconData recordStop = LucideIcons.circleStop;
  static const IconData remoteControl = LucideIcons.mousePointer2;
  static const IconData direct = LucideIcons.arrowLeftRight;
  static const IconData seed = LucideIcons.upload;
  static const IconData upload = LucideIcons.upload;
  static const IconData seedStop = LucideIcons.circleMinus;
  static const IconData miniWindow = LucideIcons.pictureInPicture2;
  static const IconData jump = LucideIcons.arrowUpRight;
  static const IconData newWindow = LucideIcons.externalLink;
  static const IconData host = LucideIcons.hardDrive;
  static const IconData night = LucideIcons.moon;
  static const IconData owner = LucideIcons.crown;
  static const IconData menu = LucideIcons.menu;
  static const IconData compose = LucideIcons.pencil;
  static const IconData chevronDown = LucideIcons.chevronDown;
  static const IconData sun = LucideIcons.sun;
  static const IconData cloudSun = LucideIcons.cloudSun;
  static const IconData cloud = LucideIcons.cloud;
  static const IconData fog = LucideIcons.cloudFog;
  static const IconData rain = LucideIcons.cloudRain;
  static const IconData snow = LucideIcons.snowflake;
  static const IconData storm = LucideIcons.cloudLightning;
  static const IconData mapPin = LucideIcons.mapPin;
  static const IconData palette = LucideIcons.palette;
  static const IconData headphones = LucideIcons.headphones;
  static const IconData headphonesOff = LucideIcons.headphoneOff;
  static const IconData expand = LucideIcons.expand;
  static const IconData callExpand = LucideIcons.panelBottomClose;
  static const IconData callCollapse = LucideIcons.panelBottomOpen;
  static const IconData tiles = LucideIcons.layoutGrid;
  static const IconData connection = LucideIcons.activity;
  static const IconData stickerAdd = LucideIcons.copyPlus;
  static const IconData spelling = LucideIcons.spellCheck;
  static const IconData cut = LucideIcons.scissors;
  static const IconData paste = LucideIcons.clipboardPaste;
  static const IconData volume = LucideIcons.volume2;
  static const IconData volumeOff = LucideIcons.volumeX;
  static const IconData recent = LucideIcons.history;
  static const IconData drop = LucideIcons.fileDown;
  static const IconData miniWindowExit = LucideIcons.maximize2;
  static const IconData compact = LucideIcons.minimize2;
  static const IconData compactExit = LucideIcons.maximize2;
}

/// Colour role of an icon.
enum AppIconTone { normal, muted, accent, success, danger, warning }

/// The size closest to [icon] with which an icon stands exactly in the middle of a [box]: the gaps
/// around it are whole pixels of the screen. Otherwise the system moves the icon by half a pixel
/// and it looks crooked.
double centredIcon(BuildContext context, {required double box, required double icon}) {
  final step = 2 / MediaQuery.devicePixelRatioOf(context);
  return box - ((box - icon) / step).round() * step;
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.tone = AppIconTone.normal, this.size = 20});

  final IconData icon;
  final AppIconTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final color = switch (tone) {
      AppIconTone.normal => c.text,
      AppIconTone.muted => c.textMuted,
      AppIconTone.accent => c.accent,
      AppIconTone.success => c.success,
      AppIconTone.danger => c.danger,
      AppIconTone.warning => c.warning,
    };
    return Icon(icon, size: size, color: color);
  }
}
