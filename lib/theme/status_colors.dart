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

  static const light = StatusColors(
    met: Color(0xFFA5D6A7),
    metText: Color(0xFF1B5E20),
    partial: Color(0xFFFFE082),
    partialText: Color(0xFF663C00),
    short: Color(0xFFEF9A9A),
    shortText: Color(0xFFB71C1C),
    missed: Color(0xFFFFEBEE),
    missedText: Color(0xFFEF5350),
    inProgress: Color(0xFF90CAF9),
    inProgressText: Color(0xFF0D47A1),
  );

  static const dark = StatusColors(
    met: Color(0xFF2E7D32),
    metText: Color(0xFFE8F5E9),
    partial: Color(0xFF8F6500),
    partialText: Color(0xFFFFF8E1),
    short: Color(0xFFC62828),
    shortText: Color(0xFFFFEBEE),
    missed: Color(0x66B71C1C),
    missedText: Color(0xFFEF9A9A),
    inProgress: Color(0xFF1565C0),
    inProgressText: Color(0xFFE3F2FD),
  );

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
    );
  }
}
