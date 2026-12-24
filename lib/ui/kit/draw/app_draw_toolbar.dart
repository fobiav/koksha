import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../app_button.dart';
import '../app_color_picker.dart';
import '../app_hover.dart';
import '../app_icon.dart';
import '../app_icon_button.dart';
import '../app_popup.dart';
import '../app_segmented.dart';
import '../app_select.dart';
import '../app_slider.dart';
import '../app_text.dart';
import '../app_text_field.dart';
import 'draw_model.dart';
import 'draw_pen.dart';

IconData _iconOf(DrawTool t) => switch (t) {
  DrawTool.move => AppIcons.moveObject,
  DrawTool.pen => AppIcons.brush,
  DrawTool.marker => AppIcons.marker,
  DrawTool.laser => AppIcons.laser,
  DrawTool.line => AppIcons.line,
  DrawTool.curve => AppIcons.curve,
  DrawTool.poly => AppIcons.poly,
  DrawTool.arrow => AppIcons.arrow,
  DrawTool.rect => AppIcons.rect,
  DrawTool.ellipse => AppIcons.ellipse,
  DrawTool.text => AppIcons.textTool,
  DrawTool.image => AppIcons.image,
  DrawTool.eraser => AppIcons.eraser,
};

String _nameOf(DrawTool t, L10n l) => switch (t) {
  DrawTool.move => l.drawMove,
  DrawTool.pen => l.drawPen,
  DrawTool.marker => l.drawMarker,
  DrawTool.laser => l.drawLaser,
  DrawTool.line => l.drawLine,
  DrawTool.curve => l.drawCurve,
  DrawTool.poly => l.drawPoly,
  DrawTool.arrow => l.drawArrow,
  DrawTool.rect => l.drawRect,
  DrawTool.ellipse => l.drawEllipse,
  DrawTool.text => l.drawText,
  DrawTool.image => l.drawImage,
  DrawTool.eraser => l.drawEraser,
};

/// Name of a tool without the explanation that follows it in the tooltip.
String drawToolName(DrawTool t, L10n l) => _nameOf(t, l).split(RegExp(r'\s*[:：—]')).first;

/// Drawing panel. The first part is the same for any tool: folding, tools, "undo", "clear" and the
/// buttons of whoever showed it ([trailing]). The second is about the chosen tool: colours, always
/// in the same place, and its settings after them. Folded, it is one button with the colour.
class AppDrawToolbar extends StatelessWidget {
  const AppDrawToolbar({
    super.key,
    required this.brush,
    required this.onBrush,
    required this.onUndo,
    required this.onClear,
    required this.onImage,
    required this.collapsed,
    required this.onCollapsed,
    this.background,
    this.onBackground,
    this.trailing = const [],
    this.onScreen = false,
    this.mouse = false,
    this.onMouse,
    this.selected,
    this.onPaste,
  });

  final DrawBrush brush;
  final ValueChanged<DrawBrush> onBrush;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onImage;
  final bool collapsed;
  final ValueChanged<bool> onCollapsed;

  /// Board background; `null` when drawing over a stream.
  final DrawBackground? background;
  final ValueChanged<DrawBackground>? onBackground;
  final List<Widget> trailing;

  /// In the narrow panel above the screen: there is no room for pop-ups.
  final bool onScreen;

  /// On the screen: the ordinary mouse is on, no tool is.
  final bool mouse;
  final ValueChanged<bool>? onMouse;

  /// On the screen: properties of the selected drawing.
  final AppDrawObjectControls? selected;

  /// On the screen: a picture from the clipboard, the panel does not hear keys.
  final VoidCallback? onPaste;

  /// Enough for the settings of any tool, so that choosing one does not change the size of the panel.
  static const _settingsWidth = 720.0;

  void _pick(DrawTool x) {
    if (onScreen) {
      // Pressing the chosen tool again returns the ordinary mouse.
      if (x == brush.tool && !mouse) return onMouse?.call(true);
      onMouse?.call(false);
    }
    onBrush(brush.copyWith(tool: x));
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    if (collapsed && !onScreen) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(icon: AppIcons.next, tooltip: l.drawExpand, onPressed: () => onCollapsed(false)),
          AppIconButton(
            icon: _iconOf(brush.tool),
            tooltip: l.drawExpand,
            active: true,
            onPressed: () => onCollapsed(false),
          ),
          const SizedBox(width: 6),
          _Swatch(color: brush.color, size: 14),
        ],
      );
    }
    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (onScreen)
          AppIconButton(icon: AppIcons.mouse, tooltip: l.penMouse, active: mouse, onPressed: () => onMouse?.call(true))
        else
          AppIconButton(icon: AppIcons.prev, tooltip: l.drawCollapse, onPressed: () => onCollapsed(true)),
        for (final x in DrawTool.values)
          // A picture is chosen by a button, not drawn.
          if (x != DrawTool.image)
            AppIconButton(
              icon: _iconOf(x),
              tooltip: _nameOf(x, l),
              active: x == brush.tool && !mouse,
              onPressed: () => _pick(x),
            ),
        SizedBox(width: t.space.m),
        if (background case final bg?) _BackgroundButton(value: bg, onChanged: onBackground!),
        AppIconButton(icon: AppIcons.image, tooltip: l.drawImage, onPressed: onImage),
        if (onPaste case final paste?) AppIconButton(icon: AppIcons.paste, tooltip: l.fieldPaste, onPressed: paste),
        AppIconButton(icon: AppIcons.undo, tooltip: l.callDrawUndo, onPressed: onUndo),
        AppIconButton(icon: AppIcons.delete, tooltip: l.callDrawClear, onPressed: onClear),
        ...trailing,
      ],
    );
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: t.space.m,
        runSpacing: t.space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          tools,
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: min(_settingsWidth, box.maxWidth), minHeight: 32),
            child: Wrap(
              spacing: t.space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: mouse ? const [] : _settings(l),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _settings(L10n l) {
    final tool = brush.tool;
    final laser = tool == DrawTool.laser;
    final width = laser ? brush.laserWidth : brush.width;
    return [
      if (tool == DrawTool.move) ?selected,
      if (tool != DrawTool.move && tool != DrawTool.eraser)
        _Colors(
          color: brush.color,
          onColor: (c) => onBrush(brush.copyWith(color: c)),
          custom: !onScreen,
        ),
      if (tool == DrawTool.text)
        _TextControls(
          style: brush.text,
          color: brush.color,
          onStyle: (s) => onBrush(brush.copyWith(text: s)),
          popups: !onScreen,
        )
      else if (tool != DrawTool.move) ...[
        _Slider(
          label: l.drawWidth,
          value: width,
          min: 1,
          max: laser ? 10 : 40,
          text: '${width.round()}',
          onChanged: (v) {
            final w = v.roundToDouble();
            onBrush(laser ? brush.copyWith(laserWidth: w) : brush.copyWith(width: w));
          },
        ),
        if (laser)
          _Slider(
            label: l.drawTail,
            value: brush.tail / 100,
            min: 2,
            max: 30,
            text: l.drawTailSeconds((brush.tail / 1000).toStringAsFixed(1).replaceAll('.', l.decimalPoint)),
            onChanged: (v) => onBrush(brush.copyWith(tail: v.round() * 100)),
          )
        else if (tool != DrawTool.eraser)
          _Slider(
            label: l.drawAlpha,
            value: brush.alpha * 100,
            min: 10,
            max: 100,
            text: '${(brush.alpha * 100).round()}%',
            onChanged: (v) => onBrush(brush.copyWith(alpha: v.round() / 100)),
          ),
      ],
      if (DrawBrush.canFade(tool)) ...[
        AppIconButton(
          icon: AppIcons.vanish,
          tooltip: l.drawFade,
          active: brush.fade > 0,
          onPressed: () => onBrush(brush.withFade(brush.fade > 0 ? 0 : DrawBrush.fadeDefault)),
        ),
        if (brush.fade > 0)
          _Slider(
            value: brush.fade.toDouble(),
            min: 1,
            max: DrawBrush.fadeMax.toDouble(),
            text: l.drawTailSeconds('${brush.fade}'),
            onChanged: (v) => onBrush(brush.withFade(v.round())),
          ),
      ],
    ];
  }
}

/// A colour circle; without `color`, a rainbow ("custom colour").
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, this.selected = false, this.size = 22, this.tooltip, this.onTap});

  final int? color;
  final bool selected;
  final double size;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final dot = Container(
      width: size,
      height: size,
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: color == null ? null : Color(color!),
        gradient: color != null
            ? null
            : const SweepGradient(
                colors: [
                  Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00), //
                  Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
                ],
              ),
        shape: BoxShape.circle,
        border: Border.all(color: selected ? c.accent : c.borderStrong, width: selected ? 3 : 1),
      ),
    );
    if (onTap == null) return dot;
    return Tooltip(
      message: tooltip ?? '',
      child: AppHover(
        circle: true,
        child: GestureDetector(onTap: onTap, child: dot),
      ),
    );
  }
}

class _Colors extends StatefulWidget {
  const _Colors({required this.color, required this.onColor, this.custom = true});

  /// Offer a custom colour.
  final bool custom;

  final int color;
  final ValueChanged<int> onColor;

  @override
  State<_Colors> createState() => _ColorsState();
}

class _ColorsState extends State<_Colors> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final custom = !drawPalette.contains(widget.color);
    return Wrap(
      children: [
        for (final c in drawPalette)
          _Swatch(
            color: c,
            selected: c == widget.color,
            tooltip: '${l.drawColor} ${colorHex(Color(c))}',
            onTap: () => widget.onColor(c),
          ),
        if (widget.custom)
          _ColorPopup(
            open: _open,
            value: widget.color,
            onChanged: widget.onColor,
            onClose: () => setState(() => _open = false),
            child: _Swatch(
              color: custom ? widget.color : null,
              selected: custom,
              tooltip: l.drawColorCustom,
              onTap: () => setState(() => _open = !_open),
            ),
          ),
      ],
    );
  }
}

class _ColorPopup extends StatelessWidget {
  const _ColorPopup({
    required this.open,
    required this.value,
    required this.onChanged,
    required this.onClose,
    required this.child,
  });

  final bool open;
  final int value;
  final ValueChanged<int> onChanged;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppPopup(
      open: open,
      below: true,
      width: 320,
      height: 330,
      onClose: onClose,
      popup: (_) => SingleChildScrollView(
        child: AppColorPicker(
          value: Color(value),
          onChanged: (c) => onChanged(c.toARGB32()),
          hueLabel: l.colorHue,
          saturationLabel: l.colorSaturation,
          brightnessLabel: l.colorBrightness,
        ),
      ),
      child: child,
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.text,
    required this.onChanged,
  });

  final String? label;
  final double value;
  final double min;
  final double max;
  final String text;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (label case final label?) Flexible(child: AppText.caption(label, maxLines: 1)),
      SizedBox(
        width: 110,
        // Not taller than the buttons: the board needs the height.
        height: 32,
        child: AppSlider(value: value, min: min, max: max, onChanged: onChanged),
      ),
      SizedBox(width: 38, child: AppText.caption(text)),
    ],
  );
}

/// Plate under the text.
enum _Plate { none, dark, light, color }

class _TextControls extends StatelessWidget {
  const _TextControls({required this.style, required this.color, required this.onStyle, this.popups = true});

  /// Without room for a list a press takes the next value.
  final bool popups;

  final DrawTextStyle style;
  final int color;
  final ValueChanged<DrawTextStyle> onStyle;

  static const _dark = 0xFF000000;
  static const _light = 0xFFFFFFFF;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final plate = switch (style.background) {
      null => _Plate.none,
      _dark => _Plate.dark,
      _light => _Plate.light,
      _ => _Plate.color,
    };
    Widget select<T>(double width, T value, List<(T, String)> options, ValueChanged<T> onChanged) {
      final at = options.indexWhere((o) => o.$1 == value);
      return SizedBox(
        width: width,
        child: popups
            ? AppSelect<T>(dense: true, value: value, options: options, onChanged: onChanged)
            : AppButton(label: options[at].$2, onPressed: () => onChanged(options[(at + 1) % options.length].$1)),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        select<DrawFont>(130, style.font, [
          (DrawFont.sans, l.drawFontSans),
          (DrawFont.round, l.drawFontRound),
          (DrawFont.serif, l.drawFontSerif),
          (DrawFont.mono, l.drawFontMono),
          (DrawFont.hand, l.drawFontHand),
          (DrawFont.poster, l.drawFontPoster),
        ], (f) => onStyle(style.copyWith(font: f))),
        AppIconButton(
          icon: AppIcons.bold,
          tooltip: l.drawTextBold,
          active: style.bold,
          onPressed: () => onStyle(style.copyWith(bold: !style.bold)),
        ),
        select<_Plate>(
          140,
          plate,
          [
            (_Plate.none, l.drawPlateNone),
            (_Plate.dark, l.drawPlateDark),
            (_Plate.light, l.drawPlateLight),
            (_Plate.color, l.drawPlateColor),
          ],
          (p) => onStyle(
            style.copyWith(
              background: () => switch (p) {
                _Plate.none => null,
                _Plate.dark => _dark,
                _Plate.light => _light,
                _Plate.color => color,
              },
            ),
          ),
        ),
        _Slider(
          label: l.drawTextSize,
          value: style.size.clamp(8, 150),
          min: 8,
          max: 150,
          text: '${style.size.round()}',
          onChanged: (v) => onStyle(style.copyWith(size: v.roundToDouble())),
        ),
      ],
    );
  }
}

/// Colour and pattern of the board (everyone sees them).
class _BackgroundButton extends StatefulWidget {
  const _BackgroundButton({required this.value, required this.onChanged});

  final DrawBackground value;
  final ValueChanged<DrawBackground> onChanged;

  @override
  State<_BackgroundButton> createState() => _BackgroundButtonState();
}

class _BackgroundButtonState extends State<_BackgroundButton> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final bg = widget.value;
    void color(int c) => widget.onChanged(DrawBackground(color: c, pattern: bg.pattern));
    return AppPopup(
      open: _open,
      below: true,
      width: 340,
      height: 420,
      onClose: () => setState(() => _open = false),
      popup: (_) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Wrap(
              children: [
                for (final c in DrawBackground.presets)
                  _Swatch(
                    color: c,
                    selected: c == bg.color,
                    size: 28,
                    tooltip: colorHex(Color(c)),
                    onTap: () => color(c),
                  ),
              ],
            ),
            AppText.section(l.drawPattern),
            AppSegmented<DrawPattern>(
              segments: [
                AppSegment(DrawPattern.none, l.drawPatternNone),
                AppSegment(DrawPattern.dots, l.drawPatternDots),
                AppSegment(DrawPattern.grid, l.drawPatternGrid),
                AppSegment(DrawPattern.lines, l.drawPatternLines),
              ],
              value: bg.pattern,
              onChanged: (p) => widget.onChanged(DrawBackground(color: bg.color, pattern: p)),
            ),
            AppText.section(l.drawColorCustom),
            AppColorPicker(
              value: Color(bg.color),
              onChanged: (c) => color(c.toARGB32()),
              hueLabel: l.colorHue,
              saturationLabel: l.colorSaturation,
              brightnessLabel: l.colorBrightness,
            ),
          ],
        ),
      ),
      child: _Swatch(
        color: bg.color,
        tooltip: l.drawBackground,
        selected: _open,
        onTap: () => setState(() => _open = !_open),
      ),
    );
  }
}

/// Properties of the selected drawing, also of a text while it is being typed, in a panel over the
/// canvas.
class AppDrawObjectPanel extends StatelessWidget {
  const AppDrawObjectPanel({super.key, required this.controls});

  final AppDrawObjectControls controls;

  static const maxWidth = 600.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.colors.surface,
      elevation: 8,
      borderRadius: BorderRadius.circular(t.radii.m),
      child: Container(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: controls,
      ),
    );
  }
}

class AppDrawObjectControls extends StatelessWidget {
  const AppDrawObjectControls({
    super.key,
    required this.stroke,
    required this.onChange,
    this.onEdit,
    this.onDelete,
    this.onScreen = false,
  });

  final DrawStroke stroke;

  final void Function(DrawStroke from, DrawStroke to) onChange;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// In the panel above the screen: no room for pop-ups, and the lock is here, not at the drawing.
  final bool onScreen;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final s = stroke;
    final text = s.tool == DrawTool.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text && !s.locked)
          _TextControls(
            style: s.style,
            color: s.color,
            onStyle: (v) => onChange(s, s.copyWith(style: v)),
            popups: !onScreen,
          ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.tool != DrawTool.image && !s.locked)
              _Colors(
                color: s.color,
                onColor: (c) => onChange(s, s.copyWith(color: c)),
                custom: !onScreen,
              ),
            if (!s.isObject && !s.locked)
              _Slider(
                label: l.drawWidth,
                value: s.width.clamp(1, 40),
                min: 1,
                max: 40,
                text: '${s.width.round()}',
                onChanged: (v) => onChange(s, s.copyWith(width: v.roundToDouble())),
              ),
            _Slider(
              label: l.drawAlpha,
              value: s.alpha * 100,
              min: 5,
              max: 100,
              text: '${(s.alpha * 100).round()}%',
              onChanged: (v) => onChange(s, s.copyWith(alpha: v.round() / 100)),
            ),
            if (onEdit case final edit?) AppIconButton(icon: AppIcons.edit, tooltip: l.drawTextEdit, onPressed: edit),
            if (onScreen)
              AppIconButton(
                icon: AppIcons.pin,
                tooltip: s.locked ? l.drawUnlock : l.drawLock,
                active: s.locked,
                onPressed: () => onChange(s, s.copyWith(locked: !s.locked)),
              ),
            if (onDelete case final delete?)
              AppIconButton(icon: AppIcons.delete, tooltip: l.msgDelete, danger: onScreen, onPressed: delete),
          ],
        ),
      ],
    );
  }
}

/// Typing a text for the screen in the panel above it: the screen itself does not hear the keyboard.
class AppDrawTextEntry extends StatefulWidget {
  const AppDrawTextEntry({
    super.key,
    required this.stroke,
    required this.onChange,
    required this.onDone,
    required this.onCancel,
  });

  /// The text as it is seen on the screen now.
  final DrawStroke stroke;
  final ValueChanged<DrawStroke> onChange;
  final VoidCallback onDone;
  final VoidCallback onCancel;

  @override
  State<AppDrawTextEntry> createState() => _AppDrawTextEntryState();
}

class _AppDrawTextEntryState extends State<AppDrawTextEntry> {
  late final _text = TextEditingController(text: widget.stroke.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.tokens.space.xs,
      children: [
        CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): widget.onCancel},
          child: AppTextField(
            controller: _text,
            hint: l.drawTextHint,
            autofocus: true,
            maxLines: 2,
            minLines: 1,
            submitOnEnter: true,
            maxLength: DrawStroke.textLimit,
            onChanged: (v) => widget.onChange(widget.stroke.copyWith(text: v)),
            onSubmitted: (_) => widget.onDone(),
          ),
        ),
        AppDrawObjectControls(
          stroke: widget.stroke,
          onChange: (_, to) => widget.onChange(to),
          onDelete: widget.onCancel,
          onScreen: true,
        ),
      ],
    );
  }
}
