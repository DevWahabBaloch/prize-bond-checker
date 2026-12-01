import 'dart:async';

import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/strings/account_strings.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/screens/bulk_check_screen.dart';
import 'package:prize_bond_checking_app/services/android_bulk_import.dart';
import 'package:prize_bond_checking_app/services/bond_checking_service.dart';
import 'package:prize_bond_checking_app/services/draw_reminder_service.dart';
import 'landing_screen.dart';
import 'package:prize_bond_checking_app/services/account_credentials.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/widgets/app_nav_screen.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.accountId});

  final String accountId;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _enteredPin = StringTokens.empty;
  String? _error;
  bool _verifying = false;

  void _onKey(String key) {
    if (_verifying || _enteredPin.length >= AppConfig.pinLength) return;
    setState(() {
      _enteredPin += key;
      _error = null;
    });
    if (_enteredPin.length == AppConfig.pinLength) unawaited(_verify(_enteredPin));
  }

  void _onDelete() {
    if (!_verifying && _enteredPin.isNotEmpty) {
      setState(() => _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1));
    }
  }

  Future<void> _verify(String pin) async {
    setState(() => _verifying = true);
    final accountId = widget.accountId;
    try {
      final storage = await AuthService.unlock(accountId, pin);
      if (!mounted) return;
      if (storage == null) {
        _resetEntry(AccountStrings.incorrectPinPleaseTryAgain);
        return;
      }
      final bulkDenomination = await AndroidBulkImport.instance.pendingDenomination(storage);
      if (!mounted || !AuthService.canUseStorage(storage)) return;
      final navigator = Navigator.of(context);
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) =>
              AuthService.canUseStorage(storage) ? const MainNavigationScreen() : PinScreen(accountId: accountId),
        ),
        (_) => false,
      );
      if (bulkDenomination != null) {
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => AuthService.canUseStorage(storage)
                ? BulkCheckScreen(denomination: bulkDenomination, restorePendingImport: true)
                : PinScreen(accountId: accountId),
          ),
        );
      }
      unawaited(_refreshAccount(storage));
      unawaited(DrawReminderService().reconcile(storage));
    } on CredentialException catch (error) {
      if (mounted) _resetEntry(error.message);
    } on AccountException catch (error) {
      if (mounted) _resetEntry(error.message);
    } catch (_) {
      if (mounted) _resetEntry(AccountStrings.couldNotUnlockThisAccountPleaseTry);
    }
  }

  void _resetEntry(String message) {
    setState(() {
      _verifying = false;
      _enteredPin = StringTokens.empty;
      _error = message;
    });
  }

  Future<void> _refreshAccount(AccountStorage storage) async {
    try {
      await BondCheckingService().refreshAccount(storage);
    } catch (error) {
      debugPrint('${AccountStrings.couldNotRefreshAccountDraws}$error');
    }
  }

  void _showForgotPinDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AccountStrings.forgotPin),
        content: const Text(AccountStrings.askTheLocalAdministratorToResetYour),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text(AccountStrings.close))],
      ),
    );
  }

  Future<void> _switchAccounts() async {
    setState(() => _verifying = true);
    try {
      await AuthService.logout();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(AccountStrings.thePreviousAccountMayStillBeSelected)));
      }
    }
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const LandingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final width = size.width;
    final height = size.height;

    final horizontalPadding = width * 0.06;

    final keySize = width * 0.2 > 80 ? 80.0 : width * 0.2;

    final spacing = width * 0.03;

    final pinDotSize = width * 0.045;

    final titleSize = width * 0.065;

    final subtitleSize = width * 0.036;

    return PopScope(
      canPop: !_verifying,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height - MediaQuery.of(context).padding.top),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: height * 0.02),

                    Container(
                      width: width * 0.22 > 90 ? 90 : width * 0.22,
                      height: width * 0.22 > 90 ? 90 : width * 0.22,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(color: AppColors.brandBlue.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Icon(Icons.account_balance_wallet, color: Colors.white, size: width * 0.1),
                    ),

                    SizedBox(height: height * 0.04),

                    Text(
                      AccountStrings.enterYourPin,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: titleSize, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),

                    const SizedBox(height: 8),

                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                      child: Text(
                        '${AccountStrings.enterYour}${AppConfig.pinLength}${AccountStrings.digitPinToAccessTheApp}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: subtitleSize, color: Colors.grey[500]),
                      ),
                    ),

                    SizedBox(height: height * 0.05),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(AppConfig.pinLength, (i) {
                        final filled = i < _enteredPin.length;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: EdgeInsets.symmetric(horizontal: spacing * 0.5),
                          width: pinDotSize,
                          height: pinDotSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _error != null
                                ? Colors.red[400]
                                : filled
                                ? AppColors.brandBlue
                                : Colors.transparent,
                            border: Border.all(
                              color: _error != null
                                  ? Colors.red[400]!
                                  : filled
                                  ? AppColors.brandBlue
                                  : const Color(0xFFD1D5DB),
                              width: 2,
                            ),
                          ),
                        );
                      }),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red[400], fontSize: width * 0.033, fontWeight: FontWeight.w500),
                      ),
                    ],

                    SizedBox(height: height * 0.05),

                    _buildPad(keySize: keySize, spacing: spacing, fontSize: width * 0.06),

                    SizedBox(height: height * 0.03),

                    TextButton(
                      onPressed: _verifying ? null : _showForgotPinDialog,
                      child: Text(
                        AccountStrings.forgotPin,
                        style: TextStyle(color: Colors.grey[500], fontSize: width * 0.036),
                      ),
                    ),

                    TextButton(onPressed: _verifying ? null : _switchAccounts, child: const Text(AccountStrings.useAnotherAccount)),
                    SizedBox(height: height * 0.02),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPad({required double keySize, required double spacing, required double fontSize}) {
    return Column(
      children: [
        _row([AccountStrings.digitOne, AccountStrings.digitTwo, AccountStrings.digitThree], keySize, spacing, fontSize),

        SizedBox(height: spacing),

        _row([AccountStrings.digitFour, AccountStrings.digitFive, AccountStrings.digitSix], keySize, spacing, fontSize),

        SizedBox(height: spacing),

        _row([AccountStrings.digitSeven, AccountStrings.digitEight, AccountStrings.digitNine], keySize, spacing, fontSize),

        SizedBox(height: spacing),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: keySize, height: keySize),

            SizedBox(width: spacing),

            _key(AccountStrings.digitZero, keySize: keySize, fontSize: fontSize),

            SizedBox(width: spacing),

            _delKey(keySize),
          ],
        ),
      ],
    );
  }

  Widget _row(List<String> keys, double keySize, double spacing, double fontSize) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((k) {
        return Row(
          children: [
            _key(k, keySize: keySize, fontSize: fontSize),
            if (k != keys.last) SizedBox(width: spacing),
          ],
        );
      }).toList(),
    );
  }

  Widget _key(String label, {required double keySize, required double fontSize}) {
    return GestureDetector(
      onTap: () => _onKey(label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: keySize,
        height: keySize,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(keySize * 0.28),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _delKey(double keySize) {
    return GestureDetector(
      onTap: _onDelete,
      child: Container(
        width: keySize,
        height: keySize,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(keySize * 0.28),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Center(
          child: Icon(Icons.backspace_outlined, color: Colors.grey[600], size: keySize * 0.3),
        ),
      ),
    );
  }
}
