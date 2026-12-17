import 'package:material_ui/material_ui.dart';

@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.met,
    required this.metText,
    required this.partial,
    required this.partialText,
    required this.short,
    required this.shortText,
    required this.missed,
    required this.missedText,
    required this.inProgress,
    required this.inProgressText,
    required this.off,
    required this.offText,
  });

  final Color met;
  final Color metText;
  final Color partial;
  final Color partialText;
  final Color short;
  final Color shortText;
  final Color missed;
  final Color missedText;
  final Color inProgress;
  final Color inProgressText;
  final Color off;
  final Color offText;

  factory StatusColors.fromScheme(ColorScheme scheme) {
    Color containerFrom(Color seed) => ColorScheme.fromSeed(
      seedColor: seed,
      brightness: scheme.brightness,
    ).primaryContainer;
    Color fill(Color seed) => Color.lerp(seed, scheme.primary, 0.12)!;

    Color textOn(Color background) {
      if (_contrastRatio(background, scheme.onSurface) >= 4.5) {
        return scheme.onSurface;
      }
      final blackContrast = _contrastRatio(background, Colors.black);
      final whiteContrast = _contrastRatio(background, Colors.white);
      return blackContrast >= whiteContrast ? Colors.black : Colors.white;
    }

    final missedTint = Color.alphaBlend(
      containerFrom(
        scheme.error,
      ).withValues(alpha: scheme.brightness == Brightness.light ? 0.35 : 0.45),
      scheme.surface,
    );
    final met = fill(containerFrom(Colors.green));
    final partial = fill(containerFrom(Colors.amber));
    final short = fill(containerFrom(scheme.error));
    final missed = fill(missedTint);
    final inProgress = fill(containerFrom(Colors.blue));
    final off = fill(containerFrom(Colors.purple));

    return StatusColors(
      met: met,
      metText: textOn(met),
      partial: partial,
      partialText: textOn(partial),
      short: short,
      shortText: textOn(short),
      missed: missed,
      missedText: textOn(missed),
      inProgress: inProgress,
      inProgressText: textOn(inProgress),
      off: off,
      offText: textOn(off),
    );
  }

  @override
  StatusColors copyWith({
    Color? met,
    Color? metText,
    Color? partial,
    Color? partialText,
    Color? short,
    Color? shortText,
    Color? missed,
    Color? missedText,
    Color? inProgress,
    Color? inProgressText,
    Color? off,
    Color? offText,
  }) {
    return StatusColors(
      met: met ?? this.met,
      metText: metText ?? this.metText,
      partial: partial ?? this.partial,
      partialText: partialText ?? this.partialText,
      short: short ?? this.short,
      shortText: shortText ?? this.shortText,
      missed: missed ?? this.missed,
      missedText: missedText ?? this.missedText,
      inProgress: inProgress ?? this.inProgress,
      inProgressText: inProgressText ?? this.inProgressText,
      off: off ?? this.off,
      offText: offText ?? this.offText,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      met: Color.lerp(met, other.met, t)!,
      metText: Color.lerp(metText, other.metText, t)!,
      partial: Color.lerp(partial, other.partial, t)!,
      partialText: Color.lerp(partialText, other.partialText, t)!,
      short: Color.lerp(short, other.short, t)!,
      shortText: Color.lerp(shortText, other.shortText, t)!,
      missed: Color.lerp(missed, other.missed, t)!,
      missedText: Color.lerp(missedText, other.missedText, t)!,
      inProgress: Color.lerp(inProgress, other.inProgress, t)!,
      inProgressText: Color.lerp(inProgressText, other.inProgressText, t)!,
      off: Color.lerp(off, other.off, t)!,
      offText: Color.lerp(offText, other.offText, t)!,
    );
  }

  static double _contrastRatio(Color first, Color second) {
    final firstLuminance = first.computeLuminance();
    final secondLuminance = second.computeLuminance();
    final lighter = firstLuminance > secondLuminance
        ? firstLuminance
        : secondLuminance;
    final darker = firstLuminance > secondLuminance
        ? secondLuminance
        : firstLuminance;
    return (lighter + 0.05) / (darker + 0.05);
  }
}
