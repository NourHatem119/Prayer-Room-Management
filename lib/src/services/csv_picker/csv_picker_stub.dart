import 'picked_csv.dart';

export 'picked_csv.dart';

/// Non-web fallback. File picking for CSV import is only wired for the web
/// admin dashboard; on the desktop display target this is never invoked.
Future<PickedCsv?> pickCsvFile() async {
  throw UnsupportedError(
    'CSV file picking is only available on the web admin dashboard.',
  );
}
