import 'package:prize_bond_checking_app/config/strings/draw_history_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/models/draw_result_model.dart';
import 'package:prize_bond_checking_app/services/draw_service.dart';
import 'package:prize_bond_checking_app/widgets/draw_reminder_dialog.dart';
import 'package:prize_bond_checking_app/widgets/draw_filter_sheet.dart';

class DrawsScreen extends StatefulWidget {
  const DrawsScreen({super.key});

  @override
  State<DrawsScreen> createState() => _DrawsScreenState();
}

class _DrawsScreenState extends State<DrawsScreen> {
  late final _storage = AuthService.requireStorage();

  String _selectedDenomination = AppConfig.allFilter;
  final DrawService _drawService = DrawService();

  static const denominations = AppConfig.denominationFilters;
  String _selectedCity = AppConfig.allFilter;
  DateTime? _fromDate;
  DateTime? _toDate;

  List<DrawResult> _filteredDraws(List<DrawResult> all) {
    return all.where((d) {
      final matchesDenom = _selectedDenomination == AppConfig.allFilter || d.denomination == _selectedDenomination;
      final matchesCity = _selectedCity == AppConfig.allFilter || d.city == _selectedCity;
      final matchesDate =
          (_fromDate == null && _toDate == null) ||
          (() {
            try {
              final drawDt = DateFormat(DrawHistoryStrings.longDateFormat).parse(d.drawDate);
              final afterFrom = _fromDate == null || !drawDt.isBefore(_fromDate!);
              final beforeTo = _toDate == null || !drawDt.isAfter(_toDate!);
              return afterFrom && beforeTo;
            } catch (_) {
              return true;
            }
          })();
      return matchesDenom && matchesCity && matchesDate;
    }).toList();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DrawFilterSheet(
        selectedDenomination: _selectedDenomination,
        selectedCity: _selectedCity,
        fromDate: _fromDate,
        toDate: _toDate,
        onApply: (denomination, city, fromDate, toDate) {
          setState(() {
            _selectedDenomination = denomination;
            _selectedCity = city;
            _fromDate = fromDate;
            _toDate = toDate;
          });
        },
      ),
    );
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
              _buildDenominationFilter(isWide),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: Hive.box<DrawResult>(DrawService.boxName).listenable(),
                  builder: (context, Box<DrawResult> box, _) {
                    final draws = _filteredDraws(_drawService.getAll());
                    return draws.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: EdgeInsets.all(horizontalPagePadding),
                            itemCount: draws.length,
                            itemBuilder: (context, index) => _buildDrawCard(draws[index], isWide),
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
      ),
      padding: EdgeInsets.fromLTRB(isWide ? 24 : 20, topInset + 12, isWide ? 24 : 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (Navigator.canPop(context))
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              Icon(Icons.trending_up_rounded, color: Colors.white, size: isWide ? 30 : 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  DrawHistoryStrings.prizeBondDraws,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: isWide ? 26 : 22, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
                onPressed: _showFilterSheet,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppConfig.simulatedResultsLabel,
            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: isWide ? 15 : 14),
          ),
        ],
      ),
    );
  }

  Widget _buildDenominationFilter(bool isWide) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 20),
            child: const Text(
              DrawHistoryStrings.filterByDenomination,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 20),
              itemCount: denominations.length,
              itemBuilder: (context, index) {
                final denom = denominations[index];
                final isSelected = _selectedDenomination == denom;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(denom),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedDenomination = denom),
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.blueTint,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.brandBlue : AppColors.textSecondary,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 14,
                    ),
                    side: BorderSide(color: isSelected ? AppColors.brandBlue : AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
              child: const Icon(Icons.search_off_rounded, size: 64, color: AppColors.brandBlue),
            ),
            const SizedBox(height: 24),
            const Text(
              DrawHistoryStrings.noDrawsFound,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              DrawHistoryStrings.trySelectingADifferentDenomination,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawCard(DrawResult draw, bool isWide) {
    final status = _drawService.statusOf(draw);
    final isUpcoming = status == DrawStatus.upcoming;
    final isToday = status == DrawStatus.today;
    final isCompleted = status == DrawStatus.completed;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isToday) {
      statusColor = const Color(0xFFF59E0B);
      statusText = DrawHistoryStrings.drawToday;
      statusIcon = Icons.event_available;
    } else if (isUpcoming) {
      statusColor = const Color(0xFF10B981);
      statusText = '${_drawService.daysUntil(draw)}${DrawHistoryStrings.daysLeft}';
      statusIcon = Icons.access_time;
    } else {
      statusColor = AppColors.textSecondary;
      statusText = DrawHistoryStrings.completed;
      statusIcon = Icons.check_circle;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isToday ? Border.all(color: const Color(0xFFF59E0B), width: 2) : null,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showDrawDetails(draw),
          child: Padding(
            padding: EdgeInsets.all(isWide ? 22 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              draw.denomination,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            draw.drawDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isWide ? 19 : 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),

                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on, size: 14, color: AppColors.textSecondary),
                                  const SizedBox(width: 4),
                                  Text(draw.city, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.numbers, size: 14, color: AppColors.textSecondary),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${DrawHistoryStrings.drawNumberPrefix}${draw.drawNumber}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withOpacity(0.3)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, color: statusColor, size: 20),
                          const SizedBox(height: 4),
                          Text(
                            statusText,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isUpcoming || isToday) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _setReminder(draw),
                          icon: const Icon(Icons.notifications_outlined, size: 16),
                          label: const Text(DrawHistoryStrings.setReminder, overflow: TextOverflow.ellipsis),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brandBlue,
                            side: const BorderSide(color: AppColors.brandBlue),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showDrawDetails(draw),
                          icon: const Icon(Icons.info_outline, size: 16),
                          label: const Text(DrawHistoryStrings.details, overflow: TextOverflow.ellipsis),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (isCompleted) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _showDrawDetails(draw),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          DrawHistoryStrings.viewResults,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.brandBlue),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.brandBlue),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _setReminder(DrawResult draw) => showDrawReminderDialog(context, _storage, draw);

  void _showDrawDetails(DrawResult draw) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draw.denomination,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DrawHistoryStrings.drawNumberPrefix}${draw.drawNumber}${StringTokens.bulletSeparator}${draw.drawDate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      DrawHistoryStrings.drawInformation,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 20),
                    _buildDetailRow(DrawHistoryStrings.drawDate, draw.drawDate, Icons.calendar_today),
                    _buildDetailRow(DrawHistoryStrings.drawLocation, draw.city, Icons.location_on),
                    _buildDetailRow(DrawHistoryStrings.drawNumber, '${StringTokens.hash}${draw.drawNumber}', Icons.numbers),
                    if (_drawService.statusOf(draw) == DrawStatus.completed) ...[
                      _buildDetailRow(DrawHistoryStrings.firstPrizeLabel, '${draw.firstPrize}${StringTokens.dashSeparator}${draw.firstPrizeAmount}', Icons.emoji_events),
                      if (draw.secondPrize != null)
                        _buildDetailRow(
                          DrawHistoryStrings.secondPrizeLabel,
                          '${draw.secondPrize}${StringTokens.dashSeparator}${draw.secondPrizeAmount}',
                          Icons.emoji_events_outlined,
                        ),
                      if (draw.thirdPrize != null)
                        _buildDetailRow(
                          DrawHistoryStrings.thirdPrizeLabel,
                          '${draw.thirdPrize}${StringTokens.dashSeparator}${draw.thirdPrizeAmount}',
                          Icons.emoji_events_outlined,
                        ),
                    ],
                    if (_drawService.statusOf(draw) == DrawStatus.completed && draw.prizeWinners.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        DrawHistoryStrings.allPrizeWinners,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 12),
                      ...draw.prizeWinners.map(
                        (p) => _buildDetailRow(p.position, '${p.number}${StringTokens.dashSeparator}${p.amount}', Icons.confirmation_number_outlined),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (_drawService.statusOf(draw) != DrawStatus.completed) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _setReminder(draw);
                          },
                          icon: const Icon(Icons.notifications_active),
                          label: const Text(DrawHistoryStrings.enableDrawReminder),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 20, color: AppColors.brandBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
