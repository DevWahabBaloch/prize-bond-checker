import 'package:prize_bond_checking_app/config/strings/bond_check_strings.dart';
import '../config/app_config.dart';

class BondNumberExtractor {
  BondNumberExtractor._();

  static final _bondNumberPattern = RegExp(
    '${BondCheckStrings.digitWordStart}${AppConfig.bondNumberLength}${BondCheckStrings.digitWordEnd}',
  );
  static final _digits = RegExp(BondCheckStrings.digitsPattern);
  static String? extract(String recognizedText) {
    for (final match in _bondNumberPattern.allMatches(recognizedText)) {
      final candidate = match.group(0);
      if (candidate != null && isValidBondNumber(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  static bool isValidBondNumber(String candidate) {
    return candidate.length == AppConfig.bondNumberLength && _digits.hasMatch(candidate);
  }
}
