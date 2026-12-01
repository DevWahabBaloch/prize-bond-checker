import 'dart:convert';

import 'package:prize_bond_checking_app/config/strings/account_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

enum CredentialProblem { missing, corrupted, invalidKeyMaterial, unavailable }

class CredentialException implements Exception {
  const CredentialException(this.problem);

  final CredentialProblem problem;

  bool get canRecover => problem != CredentialProblem.unavailable;

  String get message => switch (problem) {
    CredentialProblem.missing => AccountStrings.thisAccountsPinKeyIsMissingAsk,
    CredentialProblem.corrupted => AccountStrings.thisAccountsPinCredentialIsDamagedAsk,
    CredentialProblem.invalidKeyMaterial => AccountStrings.thisAccountsPinKeyIsInvalidAsk,
    CredentialProblem.unavailable => AccountStrings.deviceSecureStorageIsUnavailableUnlockThe,
  };
}

class AccountCredentials {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );
  static const _androidKeys = MethodChannel(AccountStrings.prizeBondPinKeystore);
  static const _androidVerifier = AccountStrings.androidVerifier;
  static const _sharedKeyName = AccountStrings.sharedKeyName;
  static final _digestPattern = RegExp(AccountStrings.sha256HexPattern);

  static final _pinDigits = RegExp(AccountStrings.digitsPattern);

  static bool isPin(String pin) => pin.length == AppConfig.pinLength && _pinDigits.hasMatch(pin);

  static bool isLegacy(String verifier) => _digestPattern.hasMatch(verifier);

  // A fresh slot lets Hive commit the new verifier without overwriting a key still referenced by any account.
  static Future<String> create(String accountId, String pin) async {
    final generation = const Uuid().v4();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final result = await _androidMac(accountId, generation, pin: pin, create: true);
      return '$_androidVerifier${StringTokens.colon}$generation${StringTokens.colon}${result.check}${StringTokens.colon}${result.pinDigest}';
    }
    final name = _accountKeyName(accountId, generation);
    final key = Hive.generateSecureKey();
    final encodedKey = base64UrlEncode(key);
    await _useSecureStorage(() => _storage.write(key: name, value: encodedKey));
    final confirmedKey = await _readKey(name);
    final fingerprint = sha256.convert(key).toString();
    if (!_equal(sha256.convert(confirmedKey).toString(), fingerprint)) {
      throw const CredentialException(CredentialProblem.corrupted);
    }
    return '${AccountStrings.hmacV2Prefix}$generation${StringTokens.colon}$fingerprint${StringTokens.colon}${_mac(key, accountId, generation, pin)}';
  }

  static Future<void> checkCredential(String accountId, String verifier) async {
    if (!isLegacy(verifier)) await _checkVerifier(accountId, verifier);
  }

  static Future<bool> matches(String accountId, String verifier, String pin) async {
    final validPin = isPin(pin);
    if (isLegacy(verifier)) return validPin && matchesDigest(verifier, pin);
    return _checkVerifier(accountId, verifier, pin: validPin ? pin : null);
  }

  static Future<bool> _checkVerifier(String accountId, String verifier, {String? pin}) async {
    final parts = verifier.split(StringTokens.colon);
    final v1 = parts.first == AccountStrings.hmacV1 && parts.length == 3;
    final v2 = parts.first == AccountStrings.hmacV2Scheme && parts.length == 4;
    final android = parts.first == _androidVerifier && parts.length == 4;
    if ((!v1 && !v2 && !android) ||
        !Uuid.isValidUUID(fromString: parts[1]) ||
        !_digestPattern.hasMatch(parts.last) ||
        (!v1 && !_digestPattern.hasMatch(parts[2]))) {
      throw const CredentialException(CredentialProblem.corrupted);
    }
    final generation = parts[1];
    if (android) {
      final result = await _androidMac(accountId, generation, pin: pin);
      if (!_equal(result.check, parts[2])) throw const CredentialException(CredentialProblem.corrupted);
      return result.pinDigest != null && _equal(result.pinDigest!, parts.last);
    }

    final key = await _readKey(v2 ? _accountKeyName(accountId, generation) : _sharedKeyName);
    if (v2 && !_equal(sha256.convert(key).toString(), parts[2])) {
      throw const CredentialException(CredentialProblem.corrupted);
    }
    return pin != null && _equal(_mac(key, accountId, generation, pin), parts.last);
  }

  static Future<({String check, String? pinDigest})> _androidMac(
    String accountId,
    String generation, {
    String? pin,
    bool create = false,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) throw const CredentialException(CredentialProblem.missing);
    final result = await _useSecureStorage(
      () => _androidKeys.invokeMapMethod<String, String>(create ? AccountStrings.create : AccountStrings.read, {
        AccountStrings.accountId: accountId,
        AccountStrings.generation: generation,
        AccountStrings.pin2: pin,
      }),
    );
    if (result == null) {
      throw CredentialException(create ? CredentialProblem.unavailable : CredentialProblem.missing);
    }
    final check = result[AccountStrings.check];
    final pinDigest = result[AccountStrings.pinDigest];
    if (check == null ||
        !_digestPattern.hasMatch(check) ||
        (pin != null && (pinDigest == null || !_digestPattern.hasMatch(pinDigest)))) {
      throw const CredentialException(CredentialProblem.corrupted);
    }
    return (check: check, pinDigest: pinDigest);
  }

  static String _accountKeyName(String id, String generation) => '${AccountStrings.prizeBondPinVerifierKeyV2}$id${StringTokens.underscore}$generation';

  static Future<List<int>> _readKey(String name) async {
    final encoded = await _useSecureStorage(() => _storage.read(key: name));
    if (encoded == null) throw const CredentialException(CredentialProblem.missing);
    final List<int> key;
    try {
      key = base64Url.decode(encoded);
    } on FormatException {
      throw const CredentialException(CredentialProblem.corrupted);
    }
    if (key.length != 32) throw const CredentialException(CredentialProblem.invalidKeyMaterial);
    return key;
  }

  static Future<T> _useSecureStorage<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (error) {
      final details = error.details;
      // The native plugins report decoding failures with the Keychain OSStatus or the Android exception type.
      if (error.code == AccountStrings.invalidPinKey ||
          (error.code == AccountStrings.unexpectedSecurityResultCode && details == -26275) ||
          (error.code == AccountStrings.exceptionEncountered &&
              details is String &&
              (details.contains(AccountStrings.javaxCryptoAeadbadTagException) || details.contains(AccountStrings.javaxCryptoBadPaddingException)))) {
        throw const CredentialException(CredentialProblem.corrupted);
      }
      throw const CredentialException(CredentialProblem.unavailable);
    } on MissingPluginException {
      throw const CredentialException(CredentialProblem.unavailable);
    }
  }

  static bool matchesDigest(String verifier, String secret) {
    return _equal(verifier, sha256.convert(utf8.encode(secret)).toString());
  }

  static String _mac(List<int> key, String accountId, String salt, String pin) {
    return Hmac(sha256, key).convert(utf8.encode('$accountId${StringTokens.colon}$salt${StringTokens.colon}$pin')).toString();
  }

  static bool _equal(String left, String right) {
    if (left.length != right.length) return false;
    var difference = 0;
    for (var i = 0; i < left.length; i++) {
      difference |= left.codeUnitAt(i) ^ right.codeUnitAt(i);
    }
    return difference == 0;
  }
}
