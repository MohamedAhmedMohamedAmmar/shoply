import 'admin_data_cursor.dart';
import 'admin_data_record.dart';

class AdminDataPage {
  const AdminDataPage({
    required this.records,
    required this.cursor,
    required this.hasMore,
  });

  final List<AdminDataRecord> records;
  final AdminDataCursor? cursor;
  final bool hasMore;
}
