import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import 'app_logger.dart';

class ExportResult {
  const ExportResult({required this.savedPath, required this.displayPath});

  /// Filesystem path or content URI returned by the file saver.
  final String savedPath;

  /// Human-readable location of the exported file.
  final String displayPath;
}

String _buildCsvContent({
  required List<dynamic> sessions,
  required List<dynamic> monthSettingsList,
  required List<dynamic> dayMarksList,
}) {
  final dateFmt = DateFormat('yyyy-MM-dd');
  final dayFmt = DateFormat('EEE');
  final timeFmt = DateFormat('HH:mm');

  final rows = <List<dynamic>>[];

  if (sessions.isNotEmpty) {
    rows.add(['--- SESSIONS ---']);
    rows.add([
      'ID',
      'Date',
      'Day',
      'Clock In',
      'Clock Out',
      'Minutes',
      'Hours',
      'Status',
    ]);

    for (final s in sessions) {
      final DateTime clockIn = s.clockIn;
      final DateTime? out = s.clockOut;
      final mins = out?.difference(clockIn).inMinutes;

      rows.add([
        s.id,
        dateFmt.format(clockIn),
        dayFmt.format(clockIn),
        timeFmt.format(clockIn),
        out == null ? '' : timeFmt.format(out),
        mins ?? '',
        mins == null ? '' : (mins / 60).toStringAsFixed(2),
        out == null ? 'Open' : 'Completed',
      ]);
    }
  }

  if (monthSettingsList.isNotEmpty) {
    if (rows.isNotEmpty) rows.add([]);

    rows.add(['--- MONTHLY WORKING DAYS OVERRIDES ---']);
    rows.add(['Year', 'Month', 'Working Days']);

    for (final ms in monthSettingsList) {
      rows.add([ms.year, ms.month, ms.workingDays]);
    }
  }

  if (dayMarksList.isNotEmpty) {
    if (rows.isNotEmpty) rows.add([]);

    rows.add(['--- DAY MARKS ---']);
    rows.add(['Date', 'Type']);

    for (final dm in dayMarksList) {
      final typeStr = dm.type == DayMarkType.leave ? 'Leave' : 'Holiday';
      rows.add([dateFmt.format(dm.date), typeStr]);
    }
  }

  return csv.encode(rows);
}

/// Returns null when there is nothing to export.
/// Throws on save failure.
Future<ExportResult?> exportCsv(AppDatabase db) async {
  try {
    final sessions = await db.getAllSessions();
    final monthSettingsList = await db.getAllMonthSettings();
    final dayMarksList = await db.getAllDayMarks();

    if (sessions.isEmpty && monthSettingsList.isEmpty && dayMarksList.isEmpty) {
      return null;
    }

    // Generate CSV away from the UI isolate.
    final csvContent = await Isolate.run(
      () => _buildCsvContent(
        sessions: sessions,
        monthSettingsList: monthSettingsList,
        dayMarksList: dayMarksList,
      ),
    );

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'inout_sessions_$stamp.csv';

    final bytes = Uint8List.fromList(utf8.encode(csvContent));

    // Android: Save directly to Download/InOut using MediaStore.
    final savedPath = await FileSaver.instance.saveToDownloads(
      name: fileName.replaceAll('.csv', ''),
      bytes: bytes,
      fileExtension: 'csv',
      mimeType: MimeType.other,
      customMimeType: 'text/csv',
      subfolder: 'InOut',
    );

    if (savedPath == null || savedPath.isEmpty) {
      throw const FormatException(
        'File saver did not return a saved location.',
      );
    }

    const displayPath = 'Downloads/InOut';

    AppLogger.info('CSV export saved to $savedPath');

    return ExportResult(savedPath: savedPath, displayPath: displayPath);
  } catch (e, st) {
    AppLogger.error('CSV export failed', error: e, stackTrace: st);
    rethrow;
  }
}
