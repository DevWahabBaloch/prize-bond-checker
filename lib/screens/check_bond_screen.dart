import 'package:prize_bond_checking_app/config/strings/bond_check_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:prize_bond_checking_app/models/bond_check_result.dart';
import 'package:prize_bond_checking_app/services/bond_checking_service.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/screens/bulk_check_screen.dart';
import 'package:prize_bond_checking_app/screens/scanner_screen.dart';
import 'package:prize_bond_checking_app/widgets/bond_number_extractor.dart';

class CheckBondScreen extends StatefulWidget {
  final String? initialBondNumber;

  const CheckBondScreen({super.key, this.initialBondNumber});

  @override
  State<CheckBondScreen> createState() => _CheckBondScreenState();
}

class _CheckBondScreenState extends State<CheckBondScreen> {
  late final _storage = AuthService.requireStorage();

  final TextEditingController _bondNumberController = TextEditingController();
  String _selectedDenomination = AppConfig.defaultDenomination;
  bool _isChecking = false;

  final _checking = BondCheckingService();

  @override
  void initState() {
    super.initState();

    if (widget.initialBondNumber != null) {
      _bondNumberController.text = widget.initialBondNumber!;
    }
  }

  @override
  void dispose() {
    _bondNumberController.dispose();
    super.dispose();
  }

  Future<void> _checkBond() async {
    if (_isChecking) return;
    final number = _bondNumberController.text.trim();
    if (!BondNumberExtractor.isValidBondNumber(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('${BondCheckStrings.pleaseEnterAValid}${AppConfig.bondNumberLength}${BondCheckStrings.digitBondNumber}'), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isChecking = true);

    try {
      final result = await _checking.check(_storage, number, _selectedDenomination);
      if (mounted && AuthService.canUseStorage(_storage)) _showResultDialog(result);
    } catch (_) {
      if (mounted && AuthService.canUseStorage(_storage)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(BondCheckStrings.couldNotSaveTheCheckPleaseTry)));
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _showResultDialog(BondCheckResult result) {
    final win = result.win;
    final isWin = win != null;
    final unavailable = result.outcome == BondCheckOutcome.resultsUnavailable;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isWin ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isWin ? Icons.emoji_events : Icons.info_outline,
                color: isWin ? const Color(0xFF059669) : const Color(0xFF92400E),
              ),
            ),
            const SizedBox(width: 12),
            Text(isWin ? BondCheckStrings.congratulations : BondCheckStrings.checkResult),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResultRow(BondCheckStrings.bondNumber, result.number),
              _buildResultRow(BondCheckStrings.denomination, result.denomination),
              _buildResultRow(BondCheckStrings.status, result.outcome.label),
              if (isWin) ...[
                _buildResultRow(BondCheckStrings.prize, win.position),
                _buildResultRow(BondCheckStrings.amount, win.amount),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFD1FAE5), Color(0xFFA7F3D0)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.emoji_events, color: Color(0xFF059669), size: 40),
                      SizedBox(height: 8),
                      Text(
                        BondCheckStrings.youWonAPrize,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sentiment_neutral, color: Color(0xFF92400E), size: 20),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              unavailable ? BondCheckStrings.insufficientSampleResults : BondCheckStrings.noMatchInTheSampleDraws,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(result.coverage.summary, style: const TextStyle(fontSize: 12, color: Color(0xFF78350F))),
                    ],
                  ),
                ),
              ],
              if (win != null) ...[
                const SizedBox(height: 16),
                Text(
                  '${BondCheckStrings.matchedDraw}${win.drawNumber}${StringTokens.bulletSeparator}${win.drawDate}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              const Text(AppConfig.simulatedResultsLabel),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(BondCheckStrings.close)),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _bondNumberController.clear();
            },
            icon: const Icon(Icons.search),
            label: const Text(BondCheckStrings.checkAnother),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildCheckForm(),
            const SizedBox(height: 24),
            _buildQuickActions(),
            const SizedBox(height: 100),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 25),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 12),
                const Text(
                  BondCheckStrings.checkPrizeBond,
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(BondCheckStrings.enterYourBondDetailsToCheckResults, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildCheckForm() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.edit_note, color: AppColors.brandBlue, size: 24),
                SizedBox(width: 12),
                Text(
                  BondCheckStrings.enterBondDetails,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              BondCheckStrings.denomination,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedDenomination,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.monetization_on, color: AppColors.brandBlue),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
              ),
              items: AppConfig.denominations.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (val) => setState(() => _selectedDenomination = val!),
            ),
            const SizedBox(height: 20),
            const Text(
              BondCheckStrings.bondNumber,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _bondNumberController,
              keyboardType: TextInputType.number,
              maxLength: AppConfig.bondNumberLength,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: BondCheckStrings.monospace),
              decoration: InputDecoration(
                hintText: '${BondCheckStrings.enter}${AppConfig.bondNumberLength}${BondCheckStrings.digitNumber}',
                prefixIcon: const Icon(Icons.numbers, color: AppColors.brandBlue),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                counterText: StringTokens.empty,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isChecking ? null : _checkBond,
                icon: _isChecking
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search),
                label: Text(_isChecking ? BondCheckStrings.checkingInProgress : BondCheckStrings.checkBond),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  disabledBackgroundColor: const Color(0xFF9CA3AF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            BondCheckStrings.quickActions,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  icon: Icons.qr_code_scanner,
                  title: BondCheckStrings.scanBond,
                  subtitle: BondCheckStrings.useCamera,
                  gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                  onTap: () async {
                    final scan = await Navigator.push<BondScanResult>(
                      context,
                      MaterialPageRoute(builder: (_) => ScannerScreen(initialDenomination: _selectedDenomination)),
                    );
                    final result = scan?.check;
                    if (result == null || !mounted || !AuthService.canUseStorage(_storage)) return;
                    _bondNumberController.text = result.number;
                    setState(() => _selectedDenomination = result.denomination);
                    _showResultDialog(result);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionCard(
                  icon: Icons.upload_file,
                  title: BondCheckStrings.uploadList,
                  subtitle: BondCheckStrings.checkTxtCsv,
                  gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)]),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BulkCheckScreen(denomination: _selectedDenomination)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.9)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
