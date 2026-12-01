import 'dart:async';

import 'package:prize_bond_checking_app/config/strings/bulk_import_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import 'auth_service.dart';

class AndroidBulkImportReceipt {
  AndroidBulkImportReceipt._(Map<Object?, Object?> values)
    : request = values[BulkImportStrings.request] as int,
      status = values[BulkImportStrings.status] as String,
      paste = values[BulkImportStrings.paste] as String? ?? StringTokens.empty,
      fileName = values[BulkImportStrings.fileName] as String?,
      fileContent = values[BulkImportStrings.fileContent] as String?,
      selectedName = values[BulkImportStrings.selectedName] as String?,
      selectedBytes = values[BulkImportStrings.selectedBytes] as Uint8List?,
      error = values[BulkImportStrings.error] as String?;

  final int request;
  final String status;
  final String paste;
  final String? fileName;
  final String? fileContent;
  final String? selectedName;
  final Uint8List? selectedBytes;
  final String? error;
}

class AndroidBulkImport {
  AndroidBulkImport._() {
    _channel.setMethodCallHandler((call) async {
      final request = call.arguments;
      if (call.method == BulkImportStrings.changed && request is int) _changes.add(request);
    });
  }

  static final instance = AndroidBulkImport._();
  static const _channel = MethodChannel(BulkImportStrings.prizeBondAndroidBulkImport);
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final _changes = StreamController<int>.broadcast();
  Stream<int> get changes => _changes.stream;

  Future<String?> pendingDenomination(AccountStorage account) async {
    if (!supported || !AuthService.canUseStorage(account)) return null;
    try {
      final value = await _channel.invokeMethod<String>(BulkImportStrings.denomination, {BulkImportStrings.owner: account.accountId});
      return AuthService.canUseStorage(account) && AppConfig.denominations.contains(value) ? value : null;
    } catch (error) {
      debugPrint('${BulkImportStrings.couldNotRestoreBulkImport}${error.runtimeType}${StringTokens.closeParenPeriod}');
      return null;
    }
  }

  Future<int?> open(
    AccountStorage account, {
    required String denomination,
    required String paste,
    required String? fileName,
    required String? fileContent,
  }) async {
    if (!AuthService.canUseStorage(account)) return null;
    return _channel.invokeMethod<int>(BulkImportStrings.open, {
      BulkImportStrings.owner: account.accountId,
      BulkImportStrings.draft: {BulkImportStrings.denomination: denomination, BulkImportStrings.paste: paste, BulkImportStrings.fileName: fileName, BulkImportStrings.fileContent: fileContent},
    });
  }

  Future<AndroidBulkImportReceipt?> load(AccountStorage account) async {
    if (!AuthService.canUseStorage(account)) return null;
    final values = await _channel.invokeMapMethod<Object?, Object?>(BulkImportStrings.load, {BulkImportStrings.owner: account.accountId});
    if (!AuthService.canUseStorage(account) || values == null) return null;
    return AndroidBulkImportReceipt._(values);
  }

  Future<void> clear(AccountStorage account, int request) async {
    if (!AuthService.canUseStorage(account)) return;
    await _channel.invokeMethod<void>(BulkImportStrings.clear, {BulkImportStrings.owner: account.accountId, BulkImportStrings.request: request});
  }
}
