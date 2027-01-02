import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../app_button.dart';
import '../app_color_picker.dart';
import '../app_hover.dart';
import '../app_icon.dart';
import '../app_icon_button.dart';
import '../app_menu.dart';
import '../app_popup.dart';
import '../app_segmented.dart';
import '../app_select.dart';
import '../app_slider.dart';
import '../app_switch.dart';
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

/// Drawing panel: one row for any tool. Tools of one kind share a button, its second press offers the
/// others; colour, thickness and the rest are under the dot, rare things are under "More".
///
/// [onScreen]: in the narrow window above the screen there is no room for anything to open, so the
/// same things are in a second row.
class AppDrawToolbar extends StatefulWidget {
  const AppDrawToolbar({
    super.key,
    required this.brush,
    required this.onBrush,
    required this.onUndo,
    required this.onClear,
    required this.more,
    this.onDone,
    this.background,
    this.onBackground,
    this.onScreen = false,
    this.top = false,
    this.mouse = false,
    this.onMouse,
    this.selected,
  });

  final DrawBrush brush;
  final ValueChanged<DrawBrush> onBrush;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  /// What is needed rarely: pictures, saving.
  final List<AppMenuItem<VoidCallback>> more;
  final VoidCallback? onDone;

  /// Board background; `null` when drawing over a stream.
  final DrawBackground? background;
  final ValueChanged<DrawBackground>? onBackground;
  final bool onScreen;

  /// It lies at the top of the picture: everything opens downwards.
  final bool top;

  /// On the screen: the ordinary mouse is on, no tool is.
  final bool mouse;
  final ValueChanged<bool>? onMouse;

  /// On the screen: properties of the selected drawing.
  final AppDrawObjectControls? selected;

  @override
  State<AppDrawToolbar> createState() => _AppDrawToolbarState();
}

/// What is open: on the screen the second row, elsewhere only the look is kept here, the rest are menus.
enum _Part { none, look, tools, more }

class _AppDrawToolbarState extends State<AppDrawToolbar> {
  _Part _part = _Part.none;

  void _show(_Part part) => setState(() => _part = _part == part ? _Part.none : part);

  void _use(DrawTool tool) {
    setState(() => _part = _Part.none);
    widget.onMouse?.call(false);
    widget.onBrush(widget.brush.copyWith(tool: tool));
  }

  /// [more] opens the other tools of the same kind.
  void _press(DrawTool tool, [VoidCallback? more]) {
    if (widget.mouse || widget.brush.tool != tool) return _use(tool);
    more == null ? widget.onMouse?.call(true) : more();
  }

  Future<void> _menu(BuildContext button, List<AppMenuItem<VoidCallback>> items) async {
    final box = button.findRenderObject()! as RenderBox;
    final picked = await showAppMenuAbove(button, box.localToGlobal(Offset.zero) & box.size, items);
    if (mounted) picked?.call();
  }

  Widget _tool(DrawTool tool, [List<DrawTool>? kind]) {
    final l = L10n.of(context);
    Widget button([VoidCallback? more]) => Stack(
      children: [
        AppIconButton(
          icon: _iconOf(tool),
          tooltip: _nameOf(tool, l),
          active: tool == widget.brush.tool && !widget.mouse,
          onPressed: () => _press(tool, more),
        ),
        if (kind != null) const Positioned(right: 4, bottom: 4, child: IgnorePointer(child: _MoreMark())),
      ],
    );
    if (kind == null) return button();
    if (widget.onScreen) return button(() => _show(_Part.tools));
    return AppPullMenu<DrawTool>(
      items: [for (final t in kind) AppMenuItem(t, drawToolName(t, l), icon: _iconOf(t), selected: t == tool)],
      onPicked: _use,
      builder: (_, open) => button(open),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final brush = widget.brush;
    final row = Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.onScreen)
          AppIconButton(
            icon: AppIcons.mouse,
            tooltip: l.penMouse,
            active: widget.mouse,
            onPressed: () => widget.onMouse?.call(true),
          ),
        _tool(DrawTool.move),
        _tool(brush.line, DrawBrush.lines),
        _tool(DrawTool.laser),
        _tool(brush.shape, DrawBrush.shapes),
        _tool(DrawTool.text),
        _tool(DrawTool.eraser),
        SizedBox(width: t.space.s),
        _LookButton(brush: brush, open: _part == _Part.look, onPressed: () => _show(_Part.look)),
        if (widget.background case final bg?) _BackgroundButton(value: bg, onChanged: widget.onBackground!),
        SizedBox(width: t.space.s),
        AppIconButton(icon: AppIcons.undo, tooltip: l.callDrawUndo, onPressed: widget.onUndo),
        AppIconButton(icon: AppIcons.delete, tooltip: l.callDrawClear, onPressed: widget.onClear),
        Builder(
          builder: (button) => AppIconButton(
            icon: AppIcons.more,
            tooltip: l.chatMore,
            active: _part == _Part.more,
            onPressed: () => widget.onScreen ? _show(_Part.more) : unawaited(_menu(button, widget.more)),
          ),
        ),
        if (widget.onDone case final done?)
          AppButton(label: l.penDone, variant: AppButtonVariant.primary, onPressed: done),
      ],
    );
    if (widget.onScreen) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: t.space.xs,
        children: [row, _second(l, t)],
      );
    }
    return Center(
      heightFactor: 1,
      child: AppPopup(
        open: _part == _Part.look,
        below: widget.top,
        width: 320,
        height: null,
        onClose: () => setState(() => _part = _Part.none),
        popup: (_) => SingleChildScrollView(
          child: _Look(brush: brush, onBrush: widget.onBrush),
        ),
        child: Material(
          color: t.colors.surface,
          elevation: t.lift,
          borderRadius: BorderRadius.circular(t.radii.l),
          child: Padding(padding: EdgeInsets.all(t.space.xs), child: row),
        ),
      ),
    );
  }

  Widget _second(L10n l, AppTokens t) {
    final brush = widget.brush;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.sizes.row),
      child: Wrap(
        spacing: t.space.s,
        runSpacing: t.space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (_part == _Part.more)
            for (final i in widget.more) AppButton(label: i.label, icon: i.icon, onPressed: i.value)
          else if (widget.mouse)
            const SizedBox.shrink()
          else if (_part == _Part.tools)
            for (final x in brush.tool == brush.line ? DrawBrush.lines : DrawBrush.shapes)
              AppButton(
                label: drawToolName(x, l),
                icon: _iconOf(x),
                variant: x == brush.tool ? AppButtonVariant.primary : AppButtonVariant.secondary,
                onPressed: () => _use(x),
              )
          else if (brush.tool == DrawTool.move)
            ?widget.selected
          else
            ..._look(l, brush, widget.onBrush),
        ],
      ),
    );
  }
}

/// A button with more under it: a corner in its corner.
class _MoreMark extends StatelessWidget {
  const _MoreMark();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(4), painter: _CornerPainter(context.tokens.colors.textMuted));
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_CornerPainter old) => old.color != color;
}

/// The colour and, by the size of the dot, the thickness of the next drawing.
class _LookButton extends StatelessWidget {
  const _LookButton({required this.brush, required this.open, required this.onPressed});

  final DrawBrush brush;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: L10n.of(context).drawLook,
      child: AppHover(
        borderRadius: BorderRadius.circular(t.radii.m),
        tooltip: L10n.of(context).drawLook,
        onTap: onPressed,
        child: Container(
          width: t.sizes.row,
          height: t.sizes.row,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: open ? t.colors.surfaceRaised : null,
            borderRadius: BorderRadius.circular(t.radii.m),
          ),
          child: _Swatch(color: brush.color, size: _dot(brush)),
        ),
      ),
    );
  }

  static double _dot(DrawBrush b) => b.tool == DrawTool.laser ? 8 + b.laserWidth : 8 + b.width * 0.35;
}

/// Everything about the look of the next drawing, one thing under another.
class _Look extends StatelessWidget {
  const _Look({required this.brush, required this.onBrush});

  final DrawBrush brush;
  final ValueChanged<DrawBrush> onBrush;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.tokens.space.m,
    children: _look(L10n.of(context), brush, onBrush, tall: true),
  );
}

/// Settings of the chosen tool; [tall]: in a column, where there is also room for lists.
List<Widget> _look(L10n l, DrawBrush brush, ValueChanged<DrawBrush> onBrush, {bool tall = false}) {
  final tool = brush.tool;
  final laser = tool == DrawTool.laser;
  final width = laser ? brush.laserWidth : brush.width;
  final fade = brush.fade;
  Widget seconds() => _Slider(
    wide: tall,
    value: fade.toDouble(),
    min: 1,
    max: DrawBrush.fadeMax.toDouble(),
    text: l.drawTailSeconds('$fade'),
    onChanged: (v) => onBrush(brush.withFade(v.round())),
  );
  void toggleFade() => onBrush(brush.withFade(fade > 0 ? 0 : DrawBrush.fadeDefault));
  return [
    if (tool != DrawTool.eraser)
      _Colors(
        color: brush.color,
        onColor: (c) => onBrush(brush.copyWith(color: c)),
        custom: tall,
      ),
    if (tool == DrawTool.text)
      _TextControls(
        style: brush.text,
        color: brush.color,
        onStyle: (s) => onBrush(brush.copyWith(text: s)),
        popups: tall,
      )
    else ...[
      _Slider(
        label: l.drawWidth,
        wide: tall,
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
          wide: tall,
          value: brush.tail / 100,
          min: 2,
          max: 30,
          text: l.drawTailSeconds((brush.tail / 1000).toStringAsFixed(1).replaceAll('.', l.decimalPoint)),
          onChanged: (v) => onBrush(brush.copyWith(tail: v.round() * 100)),
        )
      else if (tool != DrawTool.eraser)
        _Slider(
          label: l.drawAlpha,
          wide: tall,
          value: brush.alpha * 100,
          min: 10,
          max: 100,
          text: '${(brush.alpha * 100).round()}%',
          onChanged: (v) => onBrush(brush.copyWith(alpha: v.round() / 100)),
        ),
    ],
    if (DrawBrush.canFade(tool)) ...[
      if (tall)
        Row(
          children: [
            Expanded(child: AppText(l.drawFade)),
            Semantics(
              label: l.drawFade,
              child: AppSwitch(value: fade > 0, onChanged: (_) => toggleFade()),
            ),
          ],
        )
      else
        AppIconButton(icon: AppIcons.vanish, tooltip: l.drawFade, active: fade > 0, onPressed: toggleFade),
      if (fade > 0) seconds(),
    ],
  ];
}

/// A colour circle; without `color`, a rainbow ("custom colour").
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, this.selected = false, this.size = 24, this.tooltip, this.onTap});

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
      decoration: BoxDecoration(
        color: color == null ? null : Color(color!),
        gradient: color != null
            ? null
            : const SweepGradient(
                colors: [
                  Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00), //
                  Color(0xFF00FFFF),
                  Color(0xFF0000FF),
                  Color(0xFFFF00FF),
                  Color(0xFFFF0000),
                ],
              ),
        shape: BoxShape.circle,
        border: Border.all(color: selected ? c.accent : c.borderStrong, width: selected ? 3 : 1),
      ),
    );
    if (onTap == null) return dot;
    return AppHover(circle: true, tooltip: tooltip, onTap: onTap, child: dot);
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
    final row = Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final c in drawPalette)
          _Swatch(
            color: c,
            selected: c == widget.color,
            tooltip: '${l.drawColor} ${colorHex(Color(c))}',
            onTap: () => widget.onColor(c),
          ),
        if (widget.custom)
          _Swatch(
            color: custom ? widget.color : null,
            selected: custom,
            tooltip: l.drawColorCustom,
            onTap: () => setState(() => _open = !_open),
          ),
      ],
    );
    if (!_open) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.tokens.space.m,
      children: [
        row,
        AppColorPicker(
          value: Color(widget.color),
          onChanged: (c) => widget.onColor(c.toARGB32()),
          hueLabel: l.colorHue,
          saturationLabel: l.colorSaturation,
          brightnessLabel: l.colorBrightness,
        ),
      ],
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    this.label,
    this.wide = false,
    required this.value,
    required this.min,
    required this.max,
    required this.text,
    required this.onChanged,
  });

  final String? label;

  /// As wide as the place, the labels one under another.
  final bool wide;
  final double value;
  final double min;
  final double max;
  final String text;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final line = AppSliderLine(
      slider: AppSlider(value: value, min: min, max: max, onChanged: onChanged),
      text: text,
      textWidth: 40,
    );
    final name = label == null ? null : AppText.caption(label!, maxLines: 1);
    if (wide) {
      return Row(
        children: [
          if (name != null) ...[SizedBox(width: 112, child: name), const SizedBox(width: 8)],
          Expanded(child: line),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (name != null) ...[Flexible(child: name), const SizedBox(width: 8)],
        SizedBox(width: 150, child: line),
      ],
    );
  }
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
            ? AppSelect<T>(value: value, options: options, onChanged: onChanged)
            : AppButton(label: options[at].$2, onPressed: () => onChanged(options[(at + 1) % options.length].$1)),
      );
    }

    return Wrap(
      spacing: 8,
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
      width: 340,
      height: 420,
      onClose: () => setState(() => _open = false),
      popup: (_) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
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
      elevation: t.lift,
      borderRadius: BorderRadius.circular(t.radii.l),
      child: Container(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        padding: EdgeInsets.all(t.space.xs),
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
          spacing: 8,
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
