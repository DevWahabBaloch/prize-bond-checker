import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:prize_bond_checking_app/config/strings/bulk_import_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:file_picker/file_picker.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/models/bond_check_result.dart';
import 'package:prize_bond_checking_app/services/android_bulk_import.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/services/bond_checking_service.dart';
import 'package:prize_bond_checking_app/widgets/bond_number_extractor.dart';

class BulkCheckScreen extends StatefulWidget {
  final String denomination;
  final bool restorePendingImport;

  const BulkCheckScreen({super.key, required this.denomination, this.restorePendingImport = false});

  @override
  State<BulkCheckScreen> createState() => _BulkCheckScreenState();
}

class _BulkCheckScreenState extends State<BulkCheckScreen> {
  late final _storage = AuthService.requireStorage();

  static const _maxInputBytes = 256 * 1024;
  static const _maxEntries = 1000;
  static const _sizeError = BulkImportStrings.sizeError;

  final TextEditingController _pasteController = TextEditingController();
  final _checking = BondCheckingService();
  bool _isChecking = false;
  bool _isPicking = false;
  String? _fileName;
  String? _fileContent;
  List<_BulkCheckResult> _results = [];
  List<String>? _interruptedTokens;
  StreamSubscription<int>? _pickerEvents;
  int? _androidRequest;
  (int, String)? _appliedReceipt;
  bool _awaitingPicker = false;
  bool _loadingReceipt = false;
  bool _reloadReceipt = false;

  @override
  void initState() {
    super.initState();
    if (!AndroidBulkImport.supported) return;
    _pickerEvents = AndroidBulkImport.instance.changes.listen((request) {
      if (_androidRequest != request) return;
      _awaitingPicker = false;
      unawaited(_restoreAndroidImport());
    });
    if (widget.restorePendingImport) {
      _isPicking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_restoreAndroidImport()));
    }
  }

  @override
  void dispose() {
    unawaited(_pickerEvents?.cancel());
    _pasteController.dispose();
    super.dispose();
  }

  bool get _isActive => mounted && AuthService.canUseStorage(_storage) && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _pickFile() async {
    if (_isPicking || _isChecking || !_isActive) return;
    if (AndroidBulkImport.supported) {
      await _pickAndroidFile();
      return;
    }
    setState(() => _isPicking = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [BulkImportStrings.txt, BulkImportStrings.csv],
        withReadStream: true,
      );
      if (!_isActive || picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final content = await _readFile(file);
      if (_isActive && content != null) {
        setState(() {
          _fileName = file.name;
          _fileContent = content;
        });
      }
    } on FormatException catch (error) {
      if (_isActive) _showInputError(error.message);
    } catch (_) {
      if (_isActive) _showInputError(BulkImportStrings.couldNotReadTheSelectedFileChoose);
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _pickAndroidFile() async {
    final paste = _pasteController.text;
    if (paste.length > _maxInputBytes || utf8.encode(paste).length > _maxInputBytes) {
      _showInputError(_sizeError);
      return;
    }
    setState(() => _isPicking = true);
    _awaitingPicker = true;
    try {
      final request = await AndroidBulkImport.instance.open(
        _storage,
        denomination: widget.denomination,
        paste: paste,
        fileName: _fileName,
        fileContent: _fileContent,
      );
      if (!_isActive) return;
      if (request == null) throw StateError(BulkImportStrings.noAndroidPickerRequest);
      _androidRequest = request;
    } catch (_) {
      if (!_isActive) return;
      _awaitingPicker = false;
      setState(() => _isPicking = false);
      _showInputError(BulkImportStrings.couldNotOpenTheFilePickerPlease);
      return;
    }
    await _restoreAndroidImport();
  }

  Future<void> _restoreAndroidImport() async {
    if (!_isActive) return;
    if (_loadingReceipt) {
      _reloadReceipt = true;
      return;
    }
    _loadingReceipt = true;
    try {
      final receipt = await AndroidBulkImport.instance.load(_storage);
      if (!_isActive) return;
      if (receipt == null) {
        _awaitingPicker = false;
        setState(() => _isPicking = false);
        return;
      }
      if (receipt.status == BulkImportStrings.picking && _awaitingPicker) return;
      final version = (receipt.request, receipt.status);
      if (_appliedReceipt == version) return;
      _appliedReceipt = version;
      _androidRequest = receipt.request;
      _awaitingPicker = false;
      final error = _applyAndroidReceipt(receipt);
      if (error != null) _showInputError(error);
    } catch (_) {
      if (_isActive) {
        _awaitingPicker = false;
        setState(() => _isPicking = false);
        _showInputError(BulkImportStrings.couldNotRestoreTheFileSelectionPlease);
      }
    } finally {
      _loadingReceipt = false;
      if (_reloadReceipt) {
        _reloadReceipt = false;
        unawaited(_restoreAndroidImport());
      }
    }
  }

  String? _applyAndroidReceipt(AndroidBulkImportReceipt receipt) {
    var name = receipt.fileName;
    var content = receipt.fileContent;
    var error = switch (receipt.status) {
      BulkImportStrings.picking => BulkImportStrings.fileSelectionWasInterruptedChooseTheFile,
      BulkImportStrings.failed => BulkImportStrings.couldNotReadTheSelectedFileChoose,
      _ => receipt.error,
    };
    if (receipt.selectedName case final selectedName?) {
      try {
        content = utf8.decode(receipt.selectedBytes!);
        name = selectedName;
      } on FormatException {
        error = BulkImportStrings.useAUtf8TxtOrCsv;
      }
    }
    setState(() {
      _pasteController.text = receipt.paste;
      _fileName = name;
      _fileContent = content;
      _isPicking = false;
    });
    return error;
  }

  Future<void> _clearPendingImport() async {
    if (_androidRequest case final request?) {
      await AndroidBulkImport.instance.clear(_storage, request);
      if (_androidRequest == request) _androidRequest = null;
    }
  }

  Future<void> _discardOnBack() async {
    try {
      if (_androidRequest != null) await _clearPendingImport();
    } catch (error) {
      debugPrint('${BulkImportStrings.couldNotDiscardTheBulkImport}${error.runtimeType}${StringTokens.closeParenPeriod}');
    }
  }

  Future<String?> _readFile(PlatformFile file) async {
    if (file.size > _maxInputBytes) throw const FormatException(_sizeError);
    final stream =
        file.readStream ??
        (file.path != null ? File(file.path!).openRead() : null) ??
        (file.bytes != null ? Stream.value(file.bytes!) : null);
    if (stream == null) throw const FormatException(BulkImportStrings.couldNotReadTheSelectedFile);

    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (!_isActive) return null;
      if (chunk.length > _maxInputBytes - bytes.length) throw const FormatException(_sizeError);
      bytes.add(chunk);
    }
    try {
      return utf8.decode(bytes.takeBytes());
    } on FormatException {
      throw const FormatException(BulkImportStrings.useAUtf8TxtOrCsv);
    }
  }

  void _showInputError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error));
  }

  List<String> _parseTokens(String content) {
    final tokens = <String>{};
    var entries = 0;

    void addField(int start, int end) {
      var token = content.substring(start, end).trim();
      if (token.isEmpty) return;
      if (++entries > _maxEntries) throw const FormatException(BulkImportStrings.useAtMost1000EntriesPer);
      if (token.length == AppConfig.bondNumberLength + 2 && token.startsWith(StringTokens.doubleQuote) && token.endsWith(StringTokens.doubleQuote)) {
        final unquoted = token.substring(1, token.length - 1);
        if (BondNumberExtractor.isValidBondNumber(unquoted)) token = unquoted;
      }
      tokens.add(token);
    }

    var start = content.startsWith(StringTokens.byteOrderMark) ? 1 : 0;
    var quoted = false;
    for (var index = start; index < content.length; index++) {
      switch (content.codeUnitAt(index)) {
        case 34: // Double quote.
          quoted = !quoted;
        case 44 || 13 || 10: // Comma, CR, LF.
          if (!quoted) {
            addField(start, index);
            start = index + 1;
          }
      }
    }
    addField(start, content.length);
    return tokens.toList();
  }

  Future<void> _checkAll() async {
    if (_isPicking || _isChecking || !_isActive) return;
    final parts = [_fileContent, _pasteController.text].whereType<String>().where((part) => part.isNotEmpty);
    final combined = parts.join(StringTokens.newLine);
    final List<String> tokens;
    try {
      if (combined.length > _maxInputBytes || utf8.encode(combined).length > _maxInputBytes) {
        throw const FormatException(_sizeError);
      }
      tokens = _parseTokens(combined);
      if (tokens.isEmpty) throw const FormatException(BulkImportStrings.pickAFileOrPasteBondNumbers);
    } on FormatException catch (error) {
      _showInputError(error.message);
      return;
    }

    final resuming = listEquals(_interruptedTokens, tokens);
    final nextResults = resuming ? [..._results] : <_BulkCheckResult>[];
    setState(() {
      _isChecking = true;
      if (!resuming) _results = [];
    });

    try {
      // Only an explicit Check All starts processing. Consume the handoff before
      // applying any results so it cannot be offered again after a restart.
      await _clearPendingImport();
      for (final token in tokens.skip(nextResults.length)) {
        if (!_isActive) return;
        if (!BondNumberExtractor.isValidBondNumber(token)) {
          nextResults.add(_BulkCheckResult(token));
          continue;
        }
        final result = await _checking.check(_storage, token, widget.denomination);
        nextResults.add(_BulkCheckResult(token, result));
      }
      _interruptedTokens = null;
    } catch (_) {
      _interruptedTokens = tokens;
      if (_isActive) {
        _showInputError(
          '${BulkImportStrings.batchStoppedAfter}${nextResults.length}${BulkImportStrings.ofText}${tokens.length}${BulkImportStrings.entriesTapCheckAllToRetry}',
        );
      }
    } finally {
      if (_isActive) {
        setState(() {
          _results = nextResults;
          _isChecking = false;
        });
      }
    }
  }

  int _count(BondCheckOutcome outcome) => _results.where((row) => row.check?.outcome == outcome).length;

  @override
  Widget build(BuildContext context) {
    final headerCount = _results.isEmpty ? 1 : 2;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _androidRequest != null) unawaited(_discardOnBack());
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 44),
                itemCount: headerCount + _results.length,
                itemBuilder: (context, index) {
                  if (index == 0) return _buildInputCard();
                  if (index < headerCount) {
                    return Padding(padding: const EdgeInsets.only(top: 20, bottom: 12), child: _buildResultsSummary());
                  }
                  return _buildResultRow(_results[index - headerCount]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.brandBlue, AppColors.brandPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
      ),
      padding: const EdgeInsets.all(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 25),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    BulkImportStrings.uploadBondList,
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(widget.denomination, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            BulkImportStrings.batchInput,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isChecking || _isPicking ? null : _pickFile,
              icon: const Icon(Icons.upload_file),
              label: Text(_fileName == null ? BulkImportStrings.pickTxtOrCsvFile : _fileName!),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brandBlue,
                side: const BorderSide(color: AppColors.brandBlue),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pasteController,
            enabled: !_isChecking && !_isPicking,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: BulkImportStrings.pasteNumbersSeparatedByNewLinesOr,
              prefixIcon: const Icon(Icons.content_paste, color: AppColors.brandBlue),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isChecking || _isPicking ? null : _checkAll,
              icon: _isChecking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.checklist_rtl),
              label: Text(_isChecking ? BulkImportStrings.checkingInProgress : BulkImportStrings.checkAll),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.summarize_outlined, color: AppColors.brandBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${AppConfig.simulatedResultsLabel}${StringTokens.newLine}${_count(BondCheckOutcome.win)}${BulkImportStrings.wins}${_count(BondCheckOutcome.noWin)}${BulkImportStrings.noWin}${_count(BondCheckOutcome.resultsUnavailable)}${BulkImportStrings.unavailable}${_results.where((row) => row.skipped).length}${BulkImportStrings.skipped}',
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(_BulkCheckResult result) {
    final check = result.check;
    final win = check?.win;
    final isWin = win != null;
    final color = result.skipped
        ? AppColors.error
        : isWin
        ? const Color(0xFF059669)
        : AppColors.textSecondary;
    final bg = result.skipped
        ? const Color(0xFFFEF2F2)
        : isWin
        ? const Color(0xFFD1FAE5)
        : const Color(0xFFF3F4F6);

    final subtitle = switch (check?.outcome) {
      BondCheckOutcome.win => '${BulkImportStrings.won}${win!.position}${StringTokens.space}${win.amount}${BulkImportStrings.draw}${win.drawNumber}',
      BondCheckOutcome.noWin => '${BulkImportStrings.noWinDetailPrefix}${check!.coverage.summary}',
      BondCheckOutcome.resultsUnavailable => '${BulkImportStrings.resultsUnavailable}${check!.coverage.summary}',
      null => BulkImportStrings.invalidTokenSkipped,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(
            result.skipped ? Icons.error_outline : (isWin ? Icons.emoji_events : Icons.remove_circle_outline),
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.number,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: BulkImportStrings.monospace, color: color),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulkCheckResult {
  const _BulkCheckResult(this.number, [this.check]);

  final String number;
  final BondCheckResult? check;

  bool get skipped => check == null;
}
