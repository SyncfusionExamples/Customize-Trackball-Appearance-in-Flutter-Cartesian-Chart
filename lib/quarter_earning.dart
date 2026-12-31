/// How the actual earnings compare with the estimate.
enum EarningResult { beat, missed, met, unknown }

class QuarterEarning {
  const QuarterEarning({
    required this.quarter,
    required this.announcementDate,
    required this.estimate,
    required this.actual,
  });

  /// The x-axis label.
  final String quarter;

  /// The date of the announcement, or the expected date of an upcoming one.
  final DateTime announcementDate;

  final double? estimate;

  /// Null until the earnings are announced.
  final double? actual;

  EarningResult get result {
    final double? estimate = this.estimate;
    final double? actual = this.actual;
    if (estimate == null || actual == null) {
      return EarningResult.unknown;
    }
    if (actual == estimate) {
      return EarningResult.met;
    }
    return actual > estimate ? EarningResult.beat : EarningResult.missed;
  }

  /// The difference from the estimate in percent, or null when it cannot be
  /// calculated. The magnitude of the estimate is used, so that a smaller loss
  /// than estimated is a positive difference.
  double? get differencePercent {
    final double? estimate = this.estimate;
    final double? actual = this.actual;
    if (estimate == null || actual == null || estimate == 0) {
      return null;
    }
    return (actual - estimate) / estimate.abs() * 100;
  }
}
