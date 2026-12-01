import 'package:prize_bond_checking_app/config/strings/bond_check_strings.dart';

enum BondCheckOutcome {
  win(BondCheckStrings.won),
  noWin(BondCheckStrings.noWin),
  resultsUnavailable(BondCheckStrings.resultsUnavailable);

  const BondCheckOutcome(this.label);

  final String label;
}

class DrawPeriod {
  DrawPeriod(DateTime start, DateTime end)
    : start = DateTime.utc(start.year, start.month, start.day),
      end = DateTime.utc(end.year, end.month, end.day) {
    if (this.end.isBefore(this.start)) throw ArgumentError(BondCheckStrings.theCheckPeriodMustEndOnOr);
  }

  final DateTime start;
  final DateTime end;

  bool includes(DateTime day) => !day.isBefore(start) && !day.isAfter(end);
}

class DrawCoverage {
  DrawCoverage({
    required this.catalogVersion,
    required this.period,
    required Iterable<String> expectedDrawIds,
    required Iterable<String> checkedDrawIds,
  }) : expectedDrawIds = List.unmodifiable(expectedDrawIds),
       checkedDrawIds = List.unmodifiable(checkedDrawIds);

  final int? catalogVersion;
  final DrawPeriod? period;
  final List<String> expectedDrawIds;
  final List<String> checkedDrawIds;

  bool get hasVerifiedAllExpectedDraws => expectedDrawIds.isNotEmpty && checkedDrawIds.length == expectedDrawIds.length;

  String get summary {
    if (catalogVersion == null) return BondCheckStrings.theFypSampleDrawCatalogIsUnavailable;
    if (expectedDrawIds.isEmpty) return BondCheckStrings.noEligibleFypSampleDrawsAreListed;
    final checked = checkedDrawIds.length;
    if (hasVerifiedAllExpectedDraws) return '${BondCheckStrings.allEligibleFypSampleDrawsForThis}$checked${BondCheckStrings.total}';
    return '${BondCheckStrings.eligibleFypSampleDrawsVerified}$checked${BondCheckStrings.ofText}${expectedDrawIds.length}${BondCheckStrings.expected}';
  }
}

class BondWin {
  const BondWin({
    required this.drawId,
    required this.drawNumber,
    required this.drawDate,
    required this.city,
    required this.position,
    required this.amount,
  });

  final String drawId;
  final String drawNumber;
  final String drawDate;
  final String city;
  final String position;
  final String amount;
}

class BondCheckResult {
  const BondCheckResult({required this.number, required this.denomination, required this.coverage, required this.win});

  final String number;
  final String denomination;
  final DrawCoverage coverage;
  final BondWin? win;

  bool get isSimulated => true;

  BondCheckOutcome get outcome {
    if (win != null) return BondCheckOutcome.win;
    return coverage.hasVerifiedAllExpectedDraws ? BondCheckOutcome.noWin : BondCheckOutcome.resultsUnavailable;
  }
}
