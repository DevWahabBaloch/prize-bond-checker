import 'package:prize_bond_checking_app/config/strings/account_strings.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'landing_screen.dart';
import 'pin_screen.dart';

class PendingApprovalScreen extends StatefulWidget {
  final String accountId;
  final String email;

  const PendingApprovalScreen({super.key, required this.accountId, required this.email});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  void _checkApproval() {
    final account = AuthService.selectedAccount;
    if (account != null && account.id == widget.accountId && account.isApproved && !account.isRejected) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PinScreen(accountId: account.id)));
      return;
    }
    final message = account?.id != widget.accountId
        ? AccountStrings.signInAgainToCheckThisAccount
        : account!.isRejected
        ? AccountStrings.theAdministratorDeclinedThisAccountContactThem
        : AccountStrings.stillWaitingForAdminApproval;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFFF59E0B).withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 8)),
                  ],
                ),
                child: const Icon(Icons.hourglass_top_rounded, color: Colors.white, size: 52),
              ),

              const SizedBox(height: 24),

              const Text(
                AccountStrings.awaitingApproval,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),

              const SizedBox(height: 10),

              Text(
                AccountStrings.yourRegistrationIsAwaitingLocalReviewYou,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[500], height: 1.5),
              ),

              const SizedBox(height: 12),

              if (widget.email.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.brandBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.email_outlined, color: AppColors.brandBlue, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.email,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.brandBlue, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AccountStrings.whatHappensNext,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 14),
                    _Step(AccountStrings.digitOne, AccountStrings.adminReviewsYourRegistration, AppColors.brandBlue),
                    const SizedBox(height: 10),
                    _Step(AccountStrings.digitTwo, AccountStrings.yourApprovalStatusUpdatesInTheApp, AppColors.brandPurple),
                    const SizedBox(height: 10),
                    _Step(AccountStrings.digitThree, AccountStrings.openTheAppAndEnterYourPin, const Color(0xFF10B981)),
                    const SizedBox(height: 10),
                    _Step(AccountStrings.digitFour, AccountStrings.startCheckingYourPrizeBonds, const Color(0xFFF59E0B)),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _checkApproval,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(AccountStrings.checkApprovalStatus, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LandingScreen()),
                    (route) => false,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandBlue,
                    side: const BorderSide(color: AppColors.brandBlue, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(AccountStrings.backToHome, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String step, text;
  final Color color;
  const _Step(this.step, this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Center(
            child: Text(
              step,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563))),
        ),
      ],
    );
  }
}
