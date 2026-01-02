// ignore_for_file: public_member_api_docs
import '../entities/daily_report.dart';

class ReportsQuery {
  final int fromYmd;   // مثل 20250801
  final int toYmd;     // مثل 20250831
  final String? workerId;
  final int limit;

  const ReportsQuery({
    required this.fromYmd,
    required this.toYmd,
    this.workerId,
    this.limit = 500,
  });

  // مهم جدًا لـ Riverpod .family
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ReportsQuery &&
            other.fromYmd == fromYmd &&
            other.toYmd == toYmd &&
            other.workerId == workerId &&
            other.limit == limit);
  }

  @override
  int get hashCode => Object.hash(fromYmd, toYmd, workerId, limit);

  @override
  String toString() =>
      'ReportsQuery(from=$fromYmd,to=$toYmd,workerId=$workerId,limit=$limit)';
}

abstract class ReportsRepository {
  Stream<List<DailyReport>> watchReports(ReportsQuery query);
}
