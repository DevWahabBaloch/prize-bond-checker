import 'dart:convert';

import 'package:prize_bond_checking_app/config/strings/draw_data_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';

import '../config/app_config.dart';
import '../models/draw_result_model.dart';
import '../models/prize_entry_model.dart';
import '../widgets/bond_number_extractor.dart';

/// A complete, validated manifest of the simulated draws supplied by this app version.
class DrawCatalog {
  DrawCatalog._(this.version, this.digest, Iterable<CatalogDraw> draws)
    : draws = List.unmodifiable(draws.toList()..sort((a, b) => a.day.compareTo(b.day)));

  static const asset = DrawDataStrings.asset;
  static const bundledVersion = 1;
  static const bundledCount = 21;
  static const bundledDigest = DrawDataStrings.bundledDigest;

  final int version;
  final String digest;
  final List<CatalogDraw> draws;

  factory DrawCatalog.parse(String json, {required int version, required int expectedCount, String? expectedDigest}) {
    final digest = sha256.convert(utf8.encode(json)).toString();
    if (expectedDigest != null && digest != expectedDigest) {
      throw const FormatException(DrawDataStrings.theSimulatedDrawAssetDoesNotMatch);
    }
    final rows = jsonDecode(json);
    if (version < 1 || expectedCount < 1 || rows is! List || rows.length != expectedCount) {
      throw const FormatException(DrawDataStrings.theSimulatedCatalogHasAnUnexpectedNumber);
    }

    final draws = <String, CatalogDraw>{};
    for (final (index, row) in rows.indexed) {
      try {
        if (row is! Map<String, dynamic>) throw const FormatException(DrawDataStrings.expectedADrawObject);
        final draw = CatalogDraw._parse(row);
        if (draws.containsKey(draw.id)) throw const FormatException(DrawDataStrings.duplicateDrawIdentity);
        draws[draw.id] = draw;
      } on FormatException catch (error) {
        throw FormatException('${DrawDataStrings.drawRow}${index + 1}${StringTokens.colonSpace}${error.message}');
      }
    }
    return DrawCatalog._(version, digest, draws.values);
  }
}

DateTime drawCalendarDay(DateTime date) => DateTime.utc(date.year, date.month, date.day);

class CatalogDraw {
  CatalogDraw._(this.id, this.day, this._record, this._prizes);

  static final _dateFormat = DateFormat(DrawDataStrings.longDateFormat, DrawDataStrings.enUs);
  static final _drawNumberPattern = RegExp(DrawDataStrings.digitsPattern);

  final String id;
  final DateTime day;
  final DrawResult _record;
  final Map<String, PrizeEntry> _prizes;

  String get denomination => _record.denomination;

  static DateTime parseDay(String date) => _dateFormat.parseStrict(date, true);

  static String identity(String denomination, String drawNumber, DateTime day) =>
      '${DrawDataStrings.drawIdentityPrefix}$denomination${StringTokens.pipe}$drawNumber${StringTokens.pipe}${day.toIso8601String().substring(0, 10)}';

  static String? identityOf(DrawResult draw) {
    try {
      return identity(draw.denomination, draw.drawNumber, parseDay(draw.drawDate));
    } on FormatException {
      return null;
    }
  }

  factory CatalogDraw._parse(Map<String, dynamic> row) {
    String requiredText(String key) {
      final value = row[key];
      if (value is! String || value.trim().isEmpty) throw FormatException('${DrawDataStrings.missingOrInvalid}$key${StringTokens.period}');
      return value;
    }

    final drawNumber = requiredText(DrawDataStrings.drawNumberKey);
    if (!_drawNumberPattern.hasMatch(drawNumber) || (int.tryParse(drawNumber) ?? 0) <= 0) {
      throw const FormatException(DrawDataStrings.invalidDrawNumber);
    }
    final denomination = requiredText(DrawDataStrings.denomination);
    if (!AppConfig.denominations.contains(denomination)) throw const FormatException(DrawDataStrings.unsupportedDenomination);
    final date = requiredText(DrawDataStrings.drawDate);
    final day = parseDay(date);
    if (_dateFormat.format(day) != date) throw const FormatException(DrawDataStrings.useTheCatalogDateFormat);
    final status = requiredText(DrawDataStrings.status);
    if (!const {DrawDataStrings.completed, DrawDataStrings.today, DrawDataStrings.upcoming}.contains(status) || row[DrawDataStrings.daysLeft] is! int) {
      throw const FormatException(DrawDataStrings.invalidDrawStatusOrDaysLeft);
    }
    final rawPrizes = row[DrawDataStrings.prizeWinners];
    if (rawPrizes is! List) throw const FormatException(DrawDataStrings.missingPrizeList);
    final prizes = _validatedPrizes(
      rawPrizes.map((raw) {
        if (raw is! Map<String, dynamic> || raw[DrawDataStrings.number] is! String || raw[DrawDataStrings.position] is! String || raw[DrawDataStrings.amount] is! String) {
          throw const FormatException(DrawDataStrings.invalidPrizeEntry);
        }
        return PrizeEntry()
          ..number = raw[DrawDataStrings.number] as String
          ..position = raw[DrawDataStrings.position] as String
          ..amount = raw[DrawDataStrings.amount] as String;
      }),
      requiredText(DrawDataStrings.totalPrizes),
    );

    final draw = DrawResult()
      ..drawNumber = drawNumber
      ..denomination = denomination
      ..drawDate = date
      ..city = requiredText(DrawDataStrings.city)
      ..status = status
      ..daysLeft = row[DrawDataStrings.daysLeft] as int
      ..firstPrize = requiredText(DrawDataStrings.firstPrize)
      ..firstPrizeAmount = requiredText(DrawDataStrings.firstPrizeAmount)
      ..secondPrize = _optionalText(row, DrawDataStrings.secondPrize)
      ..secondPrizeAmount = _optionalText(row, DrawDataStrings.secondPrizeAmount)
      ..thirdPrize = _optionalText(row, DrawDataStrings.thirdPrize)
      ..thirdPrizeAmount = _optionalText(row, DrawDataStrings.thirdPrizeAmount)
      ..totalPrizes = requiredText(DrawDataStrings.totalPrizes)
      ..prizeWinners = prizes.values.toList();
    _validateTopPrizes(draw, prizes);
    return CatalogDraw._(identity(denomination, drawNumber, day), day, draw, prizes);
  }

  static String? _optionalText(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is! String || value.trim().isEmpty) throw FormatException('${DrawDataStrings.invalid}$key${StringTokens.period}');
    return value;
  }

  static Map<String, PrizeEntry> _validatedPrizes(Iterable<PrizeEntry> list, String total) {
    final prizes = <String, PrizeEntry>{};
    for (final prize in list) {
      if (!BondNumberExtractor.isValidBondNumber(prize.number) || prize.position.trim().isEmpty || prize.amount.trim().isEmpty) {
        throw const FormatException(DrawDataStrings.aPrizeRequiresASixDigitNumber);
      }
      final duplicate = prizes[prize.number];
      if (duplicate != null && (duplicate.position != prize.position || duplicate.amount != prize.amount)) {
        throw const FormatException(DrawDataStrings.aWinningNumberHasConflictingPrizeEntries);
      }
      prizes[prize.number] = prize;
    }
    if (prizes.isEmpty || int.tryParse(total) != prizes.length) {
      throw const FormatException(DrawDataStrings.thePrizeListDoesNotContainThe);
    }
    return prizes;
  }

  static void _validateTopPrizes(DrawResult draw, Map<String, PrizeEntry> prizes) {
    for (final (number, amount, position) in [
      (draw.firstPrize, draw.firstPrizeAmount, DrawDataStrings.firstPrizeLabel),
      (draw.secondPrize, draw.secondPrizeAmount, DrawDataStrings.secondPrizeLabel),
      (draw.thirdPrize, draw.thirdPrizeAmount, DrawDataStrings.thirdPrizeLabel),
    ]) {
      if (number == null && amount == null) continue;
      final prize = prizes[number];
      if (prize == null || prize.position != position || prize.amount != amount) {
        throw FormatException('$position${DrawDataStrings.summaryDoesNotMatchTheWinnerList}');
      }
    }
  }

  static bool hasCompleteResults(DrawResult draw) {
    try {
      if (draw.city.trim().isEmpty) return false;
      final prizes = _validatedPrizes(draw.prizeWinners, draw.totalPrizes);
      _validateTopPrizes(draw, prizes);
      return true;
    } on FormatException {
      return false;
    }
  }

  bool matches(DrawResult draw) {
    if (draw.city != _record.city ||
        draw.firstPrize != _record.firstPrize ||
        draw.firstPrizeAmount != _record.firstPrizeAmount ||
        draw.secondPrize != _record.secondPrize ||
        draw.secondPrizeAmount != _record.secondPrizeAmount ||
        draw.thirdPrize != _record.thirdPrize ||
        draw.thirdPrizeAmount != _record.thirdPrizeAmount) {
      return false;
    }
    try {
      final prizes = _validatedPrizes(draw.prizeWinners, draw.totalPrizes);
      return prizes.length == _prizes.length &&
          prizes.values.every((prize) {
            final expected = _prizes[prize.number];
            return expected?.position == prize.position && expected?.amount == prize.amount;
          });
    } on FormatException {
      return false;
    }
  }

  ({String position, String amount})? prizeFor(String number) {
    final prize = _prizes[number];
    return prize == null ? null : (position: prize.position, amount: prize.amount);
  }

  DrawResult newRecord(DateTime seedTime) => DrawResult()
    ..drawNumber = _record.drawNumber
    ..denomination = _record.denomination
    ..drawDate = _record.drawDate
    ..city = _record.city
    ..status = _record.status
    ..daysLeft = _record.daysLeft
    ..firstPrize = _record.firstPrize
    ..firstPrizeAmount = _record.firstPrizeAmount
    ..secondPrize = _record.secondPrize
    ..secondPrizeAmount = _record.secondPrizeAmount
    ..thirdPrize = _record.thirdPrize
    ..thirdPrizeAmount = _record.thirdPrizeAmount
    ..totalPrizes = _record.totalPrizes
    ..seededAt = seedTime
    ..prizeWinners = [
      for (final prize in _prizes.values)
        PrizeEntry()
          ..number = prize.number
          ..position = prize.position
          ..amount = prize.amount,
    ];
}
