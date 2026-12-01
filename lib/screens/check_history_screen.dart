import 'package:prize_bond_checking_app/config/strings/bond_check_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:prize_bond_checking_app/models/bond_check_result.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/models/check_record_model.dart';

class CheckHistoryScreen extends StatefulWidget {
  const CheckHistoryScreen({super.key});

  @override
  State<CheckHistoryScreen> createState() => _CheckHistoryScreenState();
}

class _CheckHistoryScreenState extends State<CheckHistoryScreen> {
  late final _storage = AuthService.requireStorage();

  String _selectedDenomination = AppConfig.allFilter;
  String _selectedResult = AppConfig.allFilter;

  static const denominations = AppConfig.denominationFilters;
  final List<String> results = [AppConfig.allFilter, ...BondCheckOutcome.values.map((outcome) => outcome.label)];

  List<CheckRecord> _filtered(List<CheckRecord> all) {
    return all.where((r) {
      final matchDenom = _selectedDenomination == AppConfig.allFilter || r.denomination == _selectedDenomination;
      final matchResult = _selectedResult == AppConfig.allFilter || r.resultStatus == _selectedResult;
      return matchDenom && matchResult;
    }).toList()..sort((a, b) => b.checkedAt.compareTo(a.checkedAt));
  }

  String _formatDateTime(DateTime dt) {
    final months = [BondCheckStrings.jan, BondCheckStrings.feb, BondCheckStrings.mar, BondCheckStrings.apr, BondCheckStrings.may, BondCheckStrings.jun, BondCheckStrings.jul, BondCheckStrings.aug, BondCheckStrings.sep, BondCheckStrings.oct, BondCheckStrings.nov, BondCheckStrings.dec];
    final hour = dt.hour > 12
        ? dt.hour - 12
        : dt.hour == 0
        ? 12
        : dt.hour;
    final ampm = dt.hour >= 12 ? BondCheckStrings.pm : BondCheckStrings.am;
    final min = dt.minute.toString().padLeft(2, BondCheckStrings.digitZero);
    return '${months[dt.month - 1]}${StringTokens.space}${dt.day}${StringTokens.commaSpace}${dt.year}${StringTokens.doubleSpace}$hour${StringTokens.colon}$min${StringTokens.space}$ampm';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final topInset = MediaQuery.of(context).padding.top;
    final isWide = screenWidth >= 600;
    final maxContentWidth = isWide ? 720.0 : double.infinity;
    final horizontalPagePadding = isWide ? 24.0 : 20.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: Column(
            children: [
              _buildHeader(topInset, isWide),
              _buildFilters(isWide),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: _storage.history,
                  builder: (context, PrivateRecords<CheckRecord> box, _) {
                    final records = _filtered(box.values.toList());
                    if (records.isEmpty) return _buildEmptyState();
                    return ListView.builder(
                      padding: EdgeInsets.all(horizontalPagePadding),
                      itemCount: records.length,
                      itemBuilder: (context, i) => _buildCard(records[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double topInset, bool isWide) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.brandBlue, AppColors.brandPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
      ),

      padding: EdgeInsets.fromLTRB(8, topInset + 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  BondCheckStrings.checkHistory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: isWide ? 24 : 22, fontWeight: FontWeight.bold),
                ),
              ),

              ValueListenableBuilder(
                valueListenable: _storage.history,
                builder: (context, PrivateRecords<CheckRecord> box, _) {
                  if (box.isEmpty) return const SizedBox.shrink();
                  return IconButton(
                    icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white),
                    tooltip: BondCheckStrings.clearAllHistory,
                    onPressed: () => _confirmClearAll(box),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text(BondCheckStrings.allPreviousBondChecks, style: TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(bool isWide) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 14, isWide ? 24 : 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            BondCheckStrings.denomination,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: denominations.length,
              itemBuilder: (context, i) {
                final d = denominations[i];
                final sel = _selectedDenomination == d;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(d, style: const TextStyle(fontSize: 12)),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedDenomination = d),
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.blueTint,
                    labelStyle: TextStyle(
                      color: sel ? AppColors.brandBlue : AppColors.textSecondary,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(color: sel ? AppColors.brandBlue : AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: results.map((r) {
                final sel = _selectedResult == r;
                Color color;
                if (r == BondCheckStrings.won)
                  color = const Color(0xFF059669);
                else if (r == BondCheckStrings.noWin)
                  color = const Color(0xFFF59E0B);
                else
                  color = AppColors.brandBlue;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(r, style: const TextStyle(fontSize: 12)),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedResult = r),
                    backgroundColor: Colors.white,
                    selectedColor: color.withOpacity(0.1),
                    labelStyle: TextStyle(
                      color: sel ? color : AppColors.textSecondary,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(color: sel ? color : AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(CheckRecord record) {
    final isWin = record.resultStatus == BondCheckStrings.won;
    final statusColor = isWin ? const Color(0xFF059669) : const Color(0xFFF59E0B);
    final statusBg = isWin ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.bondNumber,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          fontFamily: BondCheckStrings.monospace,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          record.denomination,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(isWin ? Icons.emoji_events_rounded : Icons.sentiment_neutral_rounded, color: statusColor, size: 16),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            record.resultStatus,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: statusColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),

              child: Row(
                children: [
                  Flexible(child: _infoChip(Icons.numbers_outlined, '${BondCheckStrings.drawNumberPrefix}${record.drawNumber}')),
                  const SizedBox(width: 12),
                  Flexible(child: _infoChip(Icons.calendar_today_outlined, record.drawDate)),
                  const Spacer(),
                  Flexible(child: _infoChip(Icons.access_time_outlined, _formatDateTime(record.checkedAt))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
            child: const Icon(Icons.history_toggle_off_rounded, size: 64, color: AppColors.brandBlue),
          ),
          const SizedBox(height: 24),
          const Text(
            BondCheckStrings.noChecksYet,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(BondCheckStrings.yourBondCheckHistoryWillAppearHere, style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  void _confirmClearAll(PrivateRecords<CheckRecord> box) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(BondCheckStrings.clearHistory),
        content: const Text(BondCheckStrings.areYouSureYouWantToDelete),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(BondCheckStrings.cancel)),
          ElevatedButton(
            onPressed: () async {
              if (!AuthService.canUseStorage(_storage)) return;
              await box.clear();
              if (!mounted || !context.mounted || !AuthService.canUseStorage(_storage)) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(BondCheckStrings.checkHistoryCleared),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(BondCheckStrings.clearAll, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
