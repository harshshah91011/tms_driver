import 'package:flutter/material.dart';

/// Design system shared with the TMS website: warm paper background, deep navy ink,
/// signal amber accent, and status tones that always pair a colour with an icon and a word.
///
/// Read colours with `context.palette` instead of hard-coding them.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.canvas, required this.panel, required this.surface, required this.line,
    required this.ink, required this.muted, required this.accent, required this.accentSoft, required this.accentInk,
    required this.hero, required this.heroInk, required this.heroMuted,
    required this.button, required this.buttonInk,
    required this.neutral, required this.neutralBg,
    required this.info, required this.infoBg,
    required this.good, required this.goodBg,
    required this.warn, required this.warnBg,
    required this.danger, required this.dangerBg,
  });

  /// Page, slightly raised panel (tracks, grouped rows), card.
  final Color canvas, panel, surface, line;
  final Color ink, muted;

  /// Signal amber, its soft tint, and readable text on the tint.
  final Color accent, accentSoft, accentInk;

  /// Dark feature card (active trip, balance).
  final Color hero, heroInk, heroMuted;

  /// Primary button.
  final Color button, buttonInk;

  final Color neutral, neutralBg, info, infoBg, good, goodBg, warn, warnBg, danger, dangerBg;

  static const light = Palette(
    canvas: Color(0xFFF3F1EC), panel: Color(0xFFEAE7DF), surface: Color(0xFFFFFFFF), line: Color(0x140E1A2B),
    ink: Color(0xFF0E1A2B), muted: Color(0xFF5E6875),
    accent: Color(0xFFF5A524), accentSoft: Color(0xFFFDEFCB), accentInk: Color(0xFF8A5300),
    hero: Color(0xFF0E1A2B), heroInk: Color(0xFFF7F5F0), heroMuted: Color(0xFFA3ACB8),
    button: Color(0xFF0E1A2B), buttonInk: Color(0xFFFFFFFF),
    neutral: Color(0xFF0E1A2B), neutralBg: Color(0x0F0E1A2B),
    info: Color(0xFF1D3FA8), infoBg: Color(0xFFE0EAFF),
    good: Color(0xFF067647), goodBg: Color(0xFFDCFAE6),
    warn: Color(0xFF93370D), warnBg: Color(0xFFFEF0C7),
    danger: Color(0xFFB42318), dangerBg: Color(0xFFFEE4E2),
  );

  static const dark = Palette(
    canvas: Color(0xFF0A121D), panel: Color(0xFF1A2636), surface: Color(0xFF131E2C), line: Color(0x1AFFFFFF),
    ink: Color(0xFFF3F1EC), muted: Color(0xFF9AA4B1),
    accent: Color(0xFFF5A524), accentSoft: Color(0xFF3A2C12), accentInk: Color(0xFFF7C873),
    hero: Color(0xFF1B2A3E), heroInk: Color(0xFFF7F5F0), heroMuted: Color(0xFFA3ACB8),
    button: Color(0xFFF3F1EC), buttonInk: Color(0xFF0E1A2B),
    neutral: Color(0xFFE4E7EC), neutralBg: Color(0x14FFFFFF),
    info: Color(0xFFA4BCFD), infoBg: Color(0xFF1B2745),
    good: Color(0xFF75E0A7), goodBg: Color(0xFF0F2E22),
    warn: Color(0xFFFEC84B), warnBg: Color(0xFF3A2A10),
    danger: Color(0xFFFDA29B), dangerBg: Color(0xFF3D1715),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) => t < 0.5 || other == null ? this : other;
}

extension PaletteContext on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>() ?? Palette.light;
  TextTheme get text => Theme.of(this).textTheme;
}

const radiusCard = 16.0;
const radiusControl = 12.0;
const radiusHero = 18.0;
const fontText = 'Inter';
const fontDisplay = 'InterTight';
const pagePadding = EdgeInsets.fromLTRB(20, 8, 20, 32);

ThemeData driverTheme({Brightness brightness = Brightness.light}) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0E1A2B), brightness: brightness).copyWith(
    primary: p.button, onPrimary: p.buttonInk,
    secondary: p.accent, onSecondary: const Color(0xFF0E1A2B),
    surface: p.surface, onSurface: p.ink, onSurfaceVariant: p.muted,
    surfaceContainerHighest: p.panel, surfaceContainerHigh: p.surface, surfaceContainer: p.surface, surfaceContainerLow: p.surface,
    outline: p.line, outlineVariant: p.line,
    error: p.danger, onError: Colors.white, errorContainer: p.dangerBg, onErrorContainer: p.danger,
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radiusControl), borderSide: BorderSide(color: color, width: width));
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl));
  const buttonText = TextStyle(fontFamily: fontText, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.1);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: fontText,
    colorScheme: scheme,
    extensions: [p],
    scaffoldBackgroundColor: p.canvas,
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: p.canvas, foregroundColor: p.ink, elevation: 0, scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: fontDisplay, fontSize: 18, fontWeight: FontWeight.w600, color: p.ink, letterSpacing: -0.2),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF0E1A2B),
      contentTextStyle: const TextStyle(fontFamily: fontText, color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w500),
      actionTextColor: p.accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    cardTheme: CardThemeData(
      color: p.surface, elevation: 0, margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard), side: BorderSide(color: p.line)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface, surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusHero)),
      titleTextStyle: TextStyle(fontFamily: fontDisplay, fontSize: 19, fontWeight: FontWeight.w600, color: p.ink, letterSpacing: -0.3),
      contentTextStyle: TextStyle(fontFamily: fontText, fontSize: 14.5, color: p.muted, height: 1.45),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface, surfaceTintColor: Colors.transparent, showDragHandle: true,
      dragHandleColor: p.line.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    ),
    textTheme: TextTheme(
      displaySmall: TextStyle(fontFamily: fontDisplay, fontSize: 32, fontWeight: FontWeight.w700, color: p.ink, height: 1.1, letterSpacing: -0.5),
      headlineMedium: TextStyle(fontFamily: fontDisplay, fontSize: 26, fontWeight: FontWeight.w700, color: p.ink, height: 1.15, letterSpacing: -0.4),
      headlineSmall: TextStyle(fontFamily: fontDisplay, fontSize: 22, fontWeight: FontWeight.w600, color: p.ink, height: 1.2, letterSpacing: -0.3),
      titleLarge: TextStyle(fontFamily: fontDisplay, fontSize: 18, fontWeight: FontWeight.w600, color: p.ink, letterSpacing: -0.15),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.ink, letterSpacing: -0.15),
      titleSmall: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
      bodyLarge: TextStyle(fontSize: 15.5, color: p.ink, height: 1.45),
      bodyMedium: TextStyle(fontSize: 14.5, color: p.ink, height: 1.45),
      bodySmall: TextStyle(fontSize: 12.5, color: p.muted, height: 1.4),
      labelLarge: buttonText,
      labelMedium: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.muted, letterSpacing: 0.9),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: p.surface,
      labelStyle: TextStyle(color: p.muted, fontWeight: FontWeight.w500),
      floatingLabelStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
      hintStyle: TextStyle(color: p.muted),
      border: border(p.line), enabledBorder: border(p.line),
      focusedBorder: border(p.ink, 1.6),
      errorBorder: border(p.danger), focusedErrorBorder: border(p.danger, 1.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: p.button, foregroundColor: p.buttonInk,
      disabledBackgroundColor: p.button.withValues(alpha: 0.35), disabledForegroundColor: p.buttonInk.withValues(alpha: 0.8),
      minimumSize: const Size.fromHeight(50), shape: buttonShape, textStyle: buttonText, elevation: 0,
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: p.ink, backgroundColor: p.surface,
      side: BorderSide(color: p.line, width: 1),
      minimumSize: const Size.fromHeight(50), shape: buttonShape, textStyle: buttonText,
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      foregroundColor: p.ink, textStyle: const TextStyle(fontFamily: fontText, fontSize: 14.5, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    )),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.button, foregroundColor: p.buttonInk, elevation: 0, highlightElevation: 0,
      extendedTextStyle: buttonText,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusControl)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent, linearTrackColor: p.accentSoft, circularTrackColor: Colors.transparent),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : p.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.good : p.panel),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(iconColor: p.muted, textColor: p.ink, contentPadding: const EdgeInsets.symmetric(horizontal: 16)),
    dropdownMenuTheme: DropdownMenuThemeData(menuStyle: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(p.surface),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    )),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface, surfaceTintColor: Colors.transparent, elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: p.line)),
    ),
  );
}

/// Turns API codes such as `loading_unloading` into `Loading unloading`.
String humanize(String value) {
  final text = value.replaceAll('_', ' ').trim();
  if (text.isEmpty) return text;
  if (text.length <= 3) return text.toUpperCase(); // upi, puc
  return text[0].toUpperCase() + text.substring(1);
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// ─── Status ──────────────────────────────────────────────────────────────────

enum Tone { neutral, info, good, warn, danger }

/// Picks a tone from a trip, POD, claim or settlement status.
Tone toneFor(String status) {
  final s = status.toLowerCase();
  if (s.contains('cancel') || s.contains('reject') || s.contains('fail') || s.contains('expired')) return Tone.danger;
  if (s.contains('complete') || s.contains('approved') || s.contains('verified') || s.contains('settled') || s.contains('paid') || s.contains('synced')) return Tone.good;
  if (s.contains('dispatch') || s.contains('transit') || s.contains('route')) return Tone.info;
  if (s.contains('hold') || s.contains('pending') || s.contains('waiting') || s.contains('submitted') || s.contains('review')) return Tone.warn;
  return Tone.neutral;
}

extension ToneColors on Tone {
  Color fg(Palette p) => switch (this) { Tone.neutral => p.neutral, Tone.info => p.info, Tone.good => p.good, Tone.warn => p.warn, Tone.danger => p.danger };
  Color bg(Palette p) => switch (this) { Tone.neutral => p.neutralBg, Tone.info => p.infoBg, Tone.good => p.goodBg, Tone.warn => p.warnBg, Tone.danger => p.dangerBg };
  IconData get icon => switch (this) {
    Tone.neutral => Icons.radio_button_checked_rounded,
    Tone.info => Icons.schedule_rounded,
    Tone.good => Icons.check_circle_rounded,
    Tone.warn => Icons.warning_amber_rounded,
    Tone.danger => Icons.error_rounded,
  };
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone});
  final String label;
  final Tone? tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = tone ?? toneFor(label);
    return DecoratedBox(
      decoration: BoxDecoration(color: t.bg(p), borderRadius: BorderRadius.circular(99)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 4, 9, 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(t.icon, size: 12, color: t.fg(p)),
          const SizedBox(width: 4),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: t.fg(p)))),
        ]),
      ),
    );
  }
}

// ─── Layout ──────────────────────────────────────────────────────────────────

/// Small uppercase label above a heading, as on the website.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: context.text.labelMedium?.copyWith(color: color));
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.caption, this.trailing});
  final String title;
  final String? caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: context.text.titleLarge),
        if (caption != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(caption!, style: context.text.bodySmall)),
      ])),
      ?trailing,
    ]),
  );
}

/// White card with a hairline border.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.color, this.margin = const EdgeInsets.only(bottom: 12)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Card(
    margin: margin, color: color,
    child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
  );
}

/// Heading block at the top of a page.
class PageIntro extends StatelessWidget {
  const PageIntro({super.key, required this.title, this.eyebrow, this.message});
  final String title;
  final String? eyebrow, message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 4, 2, 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (eyebrow != null) ...[Eyebrow(eyebrow!, color: context.palette.accentInk), const SizedBox(height: 6)],
      Text(title, style: context.text.headlineSmall),
      if (message != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(message!, style: context.text.bodyMedium?.copyWith(color: context.palette.muted))),
    ]),
  );
}

/// Tinted rounded square holding an icon.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.tone, this.size = 40, this.accent = false});
  final IconData icon;
  final Tone? tone;
  final double size;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = accent ? p.accentSoft : tone?.bg(p) ?? p.neutralBg;
    final fg = accent ? p.accentInk : tone?.fg(p) ?? p.muted;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Icon(icon, size: size * 0.5, color: fg),
    );
  }
}

/// The brand mark: amber tile with a truck.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: context.palette.accent, borderRadius: BorderRadius.circular(size * 0.26),
    ),
    child: Icon(Icons.local_shipping_rounded, size: size * 0.55, color: const Color(0xFF0E1A2B)),
  );
}

// ─── Feedback ────────────────────────────────────────────────────────────────

class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.icon, required this.title, this.message, this.action, this.error = false, this.tone});
  final IconData icon;
  final String title;
  final String? message;
  final VoidCallback? action;
  final bool error;
  final Tone? tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = tone ?? (error ? Tone.danger : Tone.warn);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: t.bg(p), borderRadius: BorderRadius.circular(radiusControl),
        child: InkWell(
          onTap: action, borderRadius: BorderRadius.circular(radiusControl),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: t.fg(p), size: 20),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: t.fg(p), fontSize: 14)),
                if (message != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(message!, style: TextStyle(color: t.fg(p).withValues(alpha: 0.85), fontSize: 13, height: 1.4))),
              ])),
              if (action != null) Icon(Icons.chevron_right_rounded, color: t.fg(p)),
            ]),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message});
  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    child: Center(child: Column(children: [
      IconBadge(icon, size: 48),
      const SizedBox(height: 14),
      Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
      if (message != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(message!, style: context.text.bodySmall, textAlign: TextAlign.center)),
    ])),
  );
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key});
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(strokeWidth: 3)));
}

// ─── Actions ─────────────────────────────────────────────────────────────────

/// Main call to action: ink button with an amber arrow tile at its end, as on the website.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon = Icons.arrow_forward_rounded, this.busy = false, this.busyLabel, this.danger = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool busy, danger;
  final String? busyLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = danger ? p.danger : p.button;
    final fg = danger ? Colors.white : p.buttonInk;
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true, enabled: enabled,
      child: Material(
        color: enabled ? bg : bg.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(radiusControl),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(radiusControl),
          child: SizedBox(
            height: 54,
            child: Row(children: [
              const SizedBox(width: 18),
              Expanded(child: Text(busy ? busyLabel ?? 'Please wait…' : label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.1))),
              Padding(
                padding: const EdgeInsets.all(6),
                child: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(color: danger ? Colors.white.withValues(alpha: 0.18) : p.accent, borderRadius: BorderRadius.circular(9)),
                  child: busy
                    ? Padding(padding: const EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2.4, color: danger ? Colors.white : const Color(0xFF0E1A2B)))
                    : Icon(icon, color: danger ? Colors.white : const Color(0xFF0E1A2B), size: 20),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Grid tile for a quick action.
class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.icon, required this.label, required this.onTap, this.caption, this.tone, this.accent = false});
  final IconData icon;
  final String label;
  final String? caption;
  final VoidCallback? onTap;
  final Tone? tone;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final danger = tone == Tone.danger;
    return Material(
      color: danger ? p.dangerBg : p.surface,
      borderRadius: BorderRadius.circular(radiusCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radiusCard),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(radiusCard), border: Border.all(color: danger ? Colors.transparent : p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(icon, tone: tone, accent: accent, size: 32),
            const Spacer(),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, height: 1.2, color: danger ? p.danger : p.ink)),
            if (caption != null) Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall?.copyWith(fontSize: 12, height: 1.2)),
          ]),
        ),
      ),
    );
  }
}

/// Two or three tiles per row, equal height.
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.children, this.columns = 3});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final cols = constraints.maxWidth < 330 ? 2 : columns;
    const gap = 10.0;
    final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
    return Wrap(spacing: gap, runSpacing: gap, children: [
      for (final child in children) SizedBox(width: width, height: 108, child: child),
    ]);
  });
}

/// A list row: icon badge, title, subtitle and optional trailing widget.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.icon, this.tone, this.trailing, this.onTap, this.accent = false});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Tone? tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        if (icon != null) ...[IconBadge(icon!, tone: tone, accent: accent, size: 36), const SizedBox(width: 12)],
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: context.text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (subtitle != null && subtitle!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: context.text.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis)),
        ])),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!]
        else if (onTap != null) Icon(Icons.chevron_right_rounded, color: context.palette.muted),
      ]),
    ),
  );
}

/// Card holding several [ListRow]s separated by hairlines.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(child: Column(children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) Divider(indent: 16, endIndent: 16, color: context.palette.line),
      children[i],
    ],
  ]));
}

/// Icon + label/value line used inside cards.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.icon, required this.text, this.color, this.bold = false});
  final IconData icon;
  final String text;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.muted;
    return Row(children: [
      Icon(icon, size: 16, color: c),
      const SizedBox(width: 7),
      Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c, fontSize: 13.5, fontWeight: bold ? FontWeight.w600 : FontWeight.w500))),
    ]);
  }
}

/// Origin → destination with a dotted connector.
class RouteLine extends StatelessWidget {
  const RouteLine({super.key, required this.route, this.onDark = false, this.large = false});
  final String route;
  final bool onDark, large;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final parts = route.split(RegExp(r'\s*(?:→|->|–|—| - | to )\s*')).where((s) => s.trim().isNotEmpty).toList();
    final ink = onDark ? p.heroInk : p.ink;
    final muted = onDark ? p.heroMuted : p.muted;
    final style = TextStyle(fontFamily: fontDisplay, color: ink, fontSize: large ? 20 : 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.15, height: 1.2);
    if (parts.length < 2) return Text(route.isEmpty ? 'Route unavailable' : route, style: style, maxLines: 2, overflow: TextOverflow.ellipsis);
    Widget stop(String name, bool end) => Row(children: [
      Container(
        width: 10, height: 10,
        decoration: BoxDecoration(
          color: end ? p.accent : Colors.transparent, shape: BoxShape.circle,
          border: Border.all(color: end ? p.accent : muted, width: 2),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(child: Text(name, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      stop(parts.first, false),
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Column(children: [for (var i = 0; i < 3; i++) Container(width: 2, height: 3, margin: const EdgeInsets.symmetric(vertical: 1.5), color: muted.withValues(alpha: 0.6))]),
      ),
      stop(parts.last, true),
    ]);
  }
}

/// Pill track with a sliding white thumb, as on the website's toggles.
class SegmentToggle<T> extends StatelessWidget {
  const SegmentToggle({super.key, required this.options, required this.value, required this.onChanged});
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.panel, borderRadius: BorderRadius.circular(radiusControl)),
      child: Row(children: [
        for (final entry in options.entries) Expanded(child: Semantics(
          selected: entry.key == value, button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic,
              height: 38, alignment: Alignment.center,
              decoration: BoxDecoration(
                color: entry.key == value ? p.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: entry.key == value ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 1))] : null,
              ),
              child: Text(entry.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13.5,
                color: entry.key == value ? p.ink : p.muted,
              )),
            ),
          ),
        )),
      ]),
    );
  }
}

/// Large tap target to take or retake a photo; shows when one is attached.
class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, required this.label, required this.attached, required this.onTap, this.required = false});
  final String label;
  final bool attached, required;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: attached ? p.goodBg : p.surface,
      borderRadius: BorderRadius.circular(radiusControl),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(radiusControl),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radiusControl),
            border: Border.all(color: attached ? Colors.transparent : p.line, width: 1.2),
          ),
          child: Row(children: [
            IconBadge(attached ? Icons.check_rounded : Icons.photo_camera_outlined, tone: attached ? Tone.good : null, size: 36),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(attached ? 'Photo attached' : label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: attached ? p.good : p.ink)),
              Text(attached ? 'Tap to retake' : required ? 'Required' : 'Optional', style: context.text.bodySmall?.copyWith(color: attached ? p.good : required ? p.accentInk : p.muted)),
            ])),
            Icon(attached ? Icons.refresh_rounded : Icons.add_rounded, color: attached ? p.good : p.muted),
          ]),
        ),
      ),
    );
  }
}

/// Pinned area at the bottom of a page for the main action.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: p.canvas, border: Border(top: BorderSide(color: p.line))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

/// Labelled group of form fields inside a card.
class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.title, required this.children, this.caption});
  final String title;
  final String? caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: context.text.titleMedium),
      if (caption != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(caption!, style: context.text.bodySmall)),
      const SizedBox(height: 14),
      for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 12), children[i]],
    ]),
  );
}

/// Choice chips that wrap, for picking one option from a short list.
class ChoiceWrap<T> extends StatelessWidget {
  const ChoiceWrap({super.key, required this.options, required this.value, required this.onChanged});
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final entry in options.entries) Semantics(
        selected: entry.key == value, button: true,
        child: Material(
          color: entry.key == value ? p.button : p.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onChanged(entry.key),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: entry.key == value ? p.button : p.line, width: 1)),
              child: Text(entry.value, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5, color: entry.key == value ? p.buttonInk : p.ink)),
            ),
          ),
        ),
      ),
    ]);
  }
}
