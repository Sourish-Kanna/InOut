import 'package:flutter_test/flutter_test.dart';
import 'package:in_out/theme/status_colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('status text meets contrast in ${brightness.name} mode', () {
      final scheme = ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: brightness,
      );
      final status = StatusColors.fromScheme(scheme);
      final pairs = [
        (status.met, status.metText),
        (status.partial, status.partialText),
        (status.short, status.shortText),
        (status.missed, status.missedText),
        (status.inProgress, status.inProgressText),
        (status.off, status.offText),
      ];

      for (final (fill, text) in pairs) {
        expect(_contrastRatio(fill, text), greaterThanOrEqualTo(4.5));
      }
    });
  }
}

double _contrastRatio(Color first, Color second) {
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
