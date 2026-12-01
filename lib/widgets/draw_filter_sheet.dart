import 'package:prize_bond_checking_app/config/strings/draw_history_strings.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';

class DrawFilterSheet extends StatefulWidget {
  final String selectedDenomination;
  final String selectedCity;
  final DateTime? fromDate;
  final DateTime? toDate;
  final bool showCityFilter;
  final void Function(String denomination, String city, DateTime? fromDate, DateTime? toDate) onApply;

  const DrawFilterSheet({
    super.key,
    required this.selectedDenomination,
    required this.selectedCity,
    required this.fromDate,
    required this.toDate,
    required this.onApply,
    this.showCityFilter = true,
  });

  @override
  State<DrawFilterSheet> createState() => _DrawFilterSheetState();
}

class _DrawFilterSheetState extends State<DrawFilterSheet> {
  late String _denomination;
  late String _city;
  DateTime? _fromDate;
  DateTime? _toDate;

  static const denominations = AppConfig.denominationFilters;
  static const cities = AppConfig.drawCityFilters;

  @override
  void initState() {
    super.initState();
    _denomination = widget.selectedDenomination;
    _city = widget.selectedCity;
    _fromDate = widget.fromDate;
    _toDate = widget.toDate;
  }

  void _applyLive() => widget.onApply(_denomination, _city, _fromDate, _toDate);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  DrawHistoryStrings.filterDraws,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              DrawHistoryStrings.denomination2,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: denominations.map((d) {
                final sel = _denomination == d;
                return FilterChip(
                  label: Text(d),
                  selected: sel,
                  onSelected: (_) {
                    setState(() => _denomination = d);
                    _applyLive();
                  },
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.blueTint,
                  labelStyle: TextStyle(
                    color: sel ? AppColors.brandBlue : AppColors.textSecondary,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                  ),
                  side: BorderSide(color: sel ? AppColors.brandBlue : AppColors.border),
                );
              }).toList(),
            ),
            if (widget.showCityFilter) ...[
              const SizedBox(height: 24),
              const Text(
                DrawHistoryStrings.city2,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cities.map((c) {
                  final sel = _city == c;
                  return FilterChip(
                    label: Text(c),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _city = c);
                      _applyLive();
                    },
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.blueTint,
                    labelStyle: TextStyle(
                      color: sel ? AppColors.brandBlue : AppColors.textSecondary,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(color: sel ? AppColors.brandBlue : AppColors.border),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  DrawHistoryStrings.dateRange,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                if (_fromDate != null || _toDate != null)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _fromDate = null;
                        _toDate = null;
                      });
                      _applyLive();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(DrawHistoryStrings.clearDates, style: TextStyle(fontSize: 13)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _dateBox(label: DrawHistoryStrings.from, date: _fromDate, onTap: () => _pickDate(isFrom: true)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dateBox(label: DrawHistoryStrings.to, date: _toDate, onTap: () => _pickDate(isFrom: false)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _denomination = AppConfig.allFilter;
                        _city = AppConfig.allFilter;
                        _fromDate = null;
                        _toDate = null;
                      });
                      _applyLive();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(DrawHistoryStrings.reset),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(DrawHistoryStrings.applyFilters),
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
          ],
        ),
      ),
    );
  }

  Widget _dateBox({required String label, required DateTime? date, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: date != null ? AppColors.blueTint : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: date != null ? AppColors.brandBlue : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 16, color: date != null ? AppColors.brandBlue : const Color(0xFF9CA3AF)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                  Text(
                    date != null ? DateFormat(DrawHistoryStrings.mmmDYyyy).format(date) : DrawHistoryStrings.any,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: date != null ? AppColors.brandBlue : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.brandBlue, onPrimary: Colors.white, surface: Colors.white),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
      _applyLive();
    }
  }
}
