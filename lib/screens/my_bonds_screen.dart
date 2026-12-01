import 'package:prize_bond_checking_app/config/strings/my_bonds_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:prize_bond_checking_app/models/bond_check_result.dart';
import 'package:prize_bond_checking_app/services/bond_checking_service.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/widgets/bond_number_extractor.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/models/bond_model.dart';
import 'package:prize_bond_checking_app/screens/scanner_screen.dart';
import 'package:uuid/uuid.dart';

class MyBondsScreen extends StatefulWidget {
  const MyBondsScreen({super.key});

  @override
  State<MyBondsScreen> createState() => _MyBondsScreenState();
}

class _MyBondsScreenState extends State<MyBondsScreen> {
  late final _storage = AuthService.requireStorage();

  PrivateRecords<Bond> get _box => _storage.bonds;
  final _checking = BondCheckingService();

  String _selectedFilter = AppConfig.allFilter;
  static const filterOptions = AppConfig.denominationFilters;

  List<Bond> _filteredBonds(List<Bond> all) {
    if (_selectedFilter == AppConfig.allFilter) return all;
    return all.where((b) => b.denomination == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(),
          _buildFilterSection(),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _box,
              builder: (context, PrivateRecords<Bond> box, _) {
                final bonds = _filteredBonds(box.values.toList());
                return bonds.isEmpty ? _buildEmptyState() : _buildBondsList(bonds);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBondDialog,
        backgroundColor: AppColors.brandBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(MyBondsStrings.addBond, style: TextStyle(color: Colors.white)),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 25),
            child: Row(
              children: [
                if (Navigator.canPop(context))
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                const Icon(Icons.bookmark_rounded, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Text(
                  MyBondsStrings.myBonds,
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  onPressed: _checkAllBonds,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(MyBondsStrings.manageAndAutoCheckYourSavedBonds, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              MyBondsStrings.filterByDenomination,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filterOptions.length,
              itemBuilder: (context, index) {
                final option = filterOptions[index];
                final isSelected = _selectedFilter == option;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(option),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedFilter = option),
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

  Widget _buildBondsList(List<Bond> bonds) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: bonds.length,
      itemBuilder: (context, index) => _buildBondCard(bonds[index]),
    );
  }

  Widget _buildBondCard(Bond bond) {
    Color statusColor;
    Color statusBg;

    if (bond.status == MyBondsStrings.won) {
      statusColor = const Color(0xFF059669);
      statusBg = const Color(0xFFD1FAE5);
    } else if (bond.status == MyBondsStrings.noWin) {
      statusColor = const Color(0xFFF59E0B);
      statusBg = const Color(0xFFFEF3C7);
    } else {
      statusColor = AppColors.brandBlue;
      statusBg = AppColors.blueTint;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                          bond.denomination,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        bond.number,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          fontFamily: MyBondsStrings.monospace,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(_formatDate(bond.addedDate), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ),
                      if (bond.issueDate != null)
                        Text(
                          '${MyBondsStrings.issued}${_formatDate(bond.issueDate!)}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      if (bond.issueCity != null)
                        Text(bond.issueCity!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      if (bond.lastChecked != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.update, size: 14, color: Color(0xFF9CA3AF)),
                            const SizedBox(width: 4),
                            Text(
                              '${MyBondsStrings.lastChecked}${_formatDate(bond.lastChecked!)}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    bond.status == MyBondsStrings.active ? MyBondsStrings.active : bond.status,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _checkSingleBond(bond),
                    icon: const Icon(Icons.search, size: 16),
                    label: const Text(MyBondsStrings.checkNow),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brandBlue,
                      side: const BorderSide(color: AppColors.brandBlue),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _deleteBond(bond),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFEF2F2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
              child: const Icon(Icons.bookmark_border_rounded, size: 64, color: AppColors.brandBlue),
            ),
            const SizedBox(height: 24),
            const Text(
              MyBondsStrings.noSavedBonds,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              MyBondsStrings.addYourPrizeBondsToAutoCheck,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showAddBondDialog,
              icon: const Icon(Icons.add),
              label: const Text(MyBondsStrings.addYourFirstBond),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddBondDialog() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AddBondDialog(storage: _storage),
    );
    if (saved == true && mounted && AuthService.canUseStorage(_storage)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(MyBondsStrings.bondAddedSuccessfully)));
    }
  }

  Future<bool> _commit(Future<void> write) async {
    try {
      await write;
      return mounted && AuthService.canUseStorage(_storage);
    } catch (_) {
      if (mounted && AuthService.canUseStorage(_storage)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(MyBondsStrings.couldNotSaveTheBondChange)));
      }
      return false;
    }
  }

  Future<void> _checkSingleBond(Bond bond) async {
    final result = await _checkSavedBond(bond);
    if (result == null || !mounted || !AuthService.canUseStorage(_storage)) return;
    final win = result.win;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              win != null ? Icons.emoji_events : Icons.info_outline,
              color: win != null ? const Color(0xFF059669) : AppColors.brandBlue,
            ),
            const SizedBox(width: 12),
            Text(win != null ? MyBondsStrings.winner : MyBondsStrings.checkResult),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${MyBondsStrings.bondNumber}${bond.number}'),
            const SizedBox(height: 8),
            Text('${MyBondsStrings.denomination}${bond.denomination}'),
            const Text(AppConfig.simulatedResultsLabel),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: win != null ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    win != null ? Icons.emoji_events : Icons.sentiment_neutral,
                    color: win != null ? const Color(0xFF059669) : const Color(0xFF92400E),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      win != null
                          ? '${MyBondsStrings.wonInDraw}${win.drawNumber}${StringTokens.spaceOpenParen}${win.drawDate}${StringTokens.closeParenNewLine}${win.position}${StringTokens.bulletSeparator}${win.amount}'
                          : '${result.outcome.label}${StringTokens.newLine}${result.coverage.summary}',
                      style: TextStyle(
                        color: win != null ? const Color(0xFF059669) : const Color(0xFF92400E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(MyBondsStrings.close, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _checkAllBonds() async {
    if (_box.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(MyBondsStrings.noBondsToCheckAddBondsFirst)));
      return;
    }

    var wins = 0;
    var noWins = 0;
    var unavailable = 0;
    var failed = 0;
    for (final bond in _box.values) {
      if (!mounted || !AuthService.canUseStorage(_storage)) return;
      switch ((await _checkSavedBond(bond, showError: false))?.outcome) {
        case BondCheckOutcome.win:
          wins++;
        case BondCheckOutcome.noWin:
          noWins++;
        case BondCheckOutcome.resultsUnavailable:
          unavailable++;
        case null:
          failed++;
      }
    }

    if (!mounted || !AuthService.canUseStorage(_storage)) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppConfig.simulatedResultsLabel}${StringTokens.colonSpace}$wins${MyBondsStrings.wonSummarySeparator}$noWins${MyBondsStrings.noWinSummarySeparator}$unavailable${MyBondsStrings.resultsUnavailable}${failed > 0 ? '${StringTokens.commaSpace}$failed${MyBondsStrings.couldNotBeChecked}' : StringTokens.empty}',
        ),
        backgroundColor: wins > 0 ? const Color(0xFF059669) : AppColors.brandBlue,
      ),
    );
  }

  Future<BondCheckResult?> _checkSavedBond(Bond bond, {bool showError = true}) async {
    try {
      return await _checking.check(_storage, bond.number, bond.denomination, recordHistory: false);
    } catch (_) {
      if (showError && mounted && AuthService.canUseStorage(_storage)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(MyBondsStrings.couldNotCheckThisSavedBond)));
      }
      return null;
    }
  }

  void _deleteBond(Bond bond) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(MyBondsStrings.deleteBond),
        content: Text('${MyBondsStrings.areYouSureYouWantToDelete}${bond.number}${StringTokens.questionMark}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(MyBondsStrings.cancel)),
          ElevatedButton(
            onPressed: () async {
              if (!await _commit(_box.delete(bond)) || !context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(MyBondsStrings.bondDeletedSuccessfully)));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(MyBondsStrings.delete),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [MyBondsStrings.jan, MyBondsStrings.feb, MyBondsStrings.mar, MyBondsStrings.apr, MyBondsStrings.may, MyBondsStrings.jun, MyBondsStrings.jul, MyBondsStrings.aug, MyBondsStrings.sep, MyBondsStrings.oct, MyBondsStrings.nov, MyBondsStrings.dec];
    return '${months[dt.month - 1]}${StringTokens.space}${dt.day}${StringTokens.commaSpace}${dt.year}';
  }
}

class _AddBondDialog extends StatefulWidget {
  const _AddBondDialog({required this.storage});

  final AccountStorage storage;

  @override
  State<_AddBondDialog> createState() => _AddBondDialogState();
}

class _AddBondDialogState extends State<_AddBondDialog> {
  static const _cities = [MyBondsStrings.karachi, MyBondsStrings.lahore, MyBondsStrings.islamabad, MyBondsStrings.rawalpindi, MyBondsStrings.peshawar, MyBondsStrings.quetta, MyBondsStrings.muzaffarabad, MyBondsStrings.faisalabad];
  final _numberController = TextEditingController();
  final _bondId = const Uuid().v4();
  var _denomination = AppConfig.defaultDenomination;
  DateTime? _issueDate;
  String? _issueCity;
  String? _numberError;
  String? _saveError;
  bool _saving = false;

  bool get _isActive => mounted && AuthService.canUseStorage(widget.storage);

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _pickIssueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _issueDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (_isActive && picked != null) {
      // Keep the picked calendar date independent of later device time-zone changes.
      setState(() => _issueDate = DateTime.utc(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _scan() async {
    final scan = await Navigator.of(context).push<BondScanResult>(
      MaterialPageRoute(builder: (_) => ScannerScreen(initialDenomination: _denomination, captureOnly: true)),
    );
    if (!_isActive || scan == null) return;
    _numberController.text = scan.number;
    setState(() {
      _denomination = scan.denomination;
      _numberError = null;
    });
  }

  Future<void> _save() async {
    if (_saving || !_isActive) return;
    final number = _numberController.text.trim();
    if (!BondNumberExtractor.isValidBondNumber(number)) {
      setState(() => _numberError = '${MyBondsStrings.pleaseEnterAValid}${AppConfig.bondNumberLength}${MyBondsStrings.digitNumber}');
      return;
    }

    setState(() {
      _saving = true;
      _numberError = null;
      _saveError = null;
    });
    final now = DateTime.now();
    final bond = Bond()
      ..id = _bondId
      ..number = number
      ..denomination = _denomination
      ..status = MyBondsStrings.active
      ..addedDate = now
      ..issueDate = _issueDate
      ..issueCity = _issueCity;

    try {
      await widget.storage.bonds.addIfAbsent(_bondId, bond);
      if (_isActive) Navigator.of(context).pop(true);
    } catch (_) {
      if (_isActive) setState(() => _saveError = MyBondsStrings.couldNotSaveTheBondPleaseTry);
    } finally {
      if (_isActive) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issueDate = _issueDate;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(MyBondsStrings.addNewBond),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _numberController,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                maxLength: AppConfig.bondNumberLength,
                onChanged: (_) {
                  if (_numberError != null) setState(() => _numberError = null);
                },
                decoration: InputDecoration(
                  labelText: MyBondsStrings.bondNumber2,
                  hintText: '${MyBondsStrings.enter}${AppConfig.bondNumberLength}${MyBondsStrings.digitNumber}',
                  prefixIcon: const Icon(Icons.numbers),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  counterText: StringTokens.empty,
                  errorText: _numberError,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _denomination,
                decoration: InputDecoration(
                  labelText: MyBondsStrings.denomination2,
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: AppConfig.denominations.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: _saving ? null : (value) => setState(() => _denomination = value!),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _saving ? null : _pickIssueDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: MyBondsStrings.dateOfIssue,
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(issueDate == null ? MyBondsStrings.selectDate : '${issueDate.day}${StringTokens.slash}${issueDate.month}${StringTokens.slash}${issueDate.year}'),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _issueCity,
                decoration: InputDecoration(
                  labelText: MyBondsStrings.city,
                  prefixIcon: const Icon(Icons.location_city),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: _cities.map((city) => DropdownMenuItem(value: city, child: Text(city))).toList(),
                onChanged: _saving ? null : (value) => setState(() => _issueCity = value),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _scan,
                  icon: const Icon(Icons.qr_code_scanner, size: 16),
                  label: const Text(MyBondsStrings.scanInstead),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (_saveError case final error?) Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text(MyBondsStrings.cancel)),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_saving ? MyBondsStrings.saving : MyBondsStrings.addBond, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
