import 'package:prize_bond_checking_app/config/strings/account_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prize_bond_checking_app/services/account_credentials.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.access});

  final AdminAccess access;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _busyAccountId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  List<AccountProfile> _pendingUsers(List<AccountProfile> accounts) {
    return accounts.where((user) => !user.isApproved && !user.isRejected).toList()
      ..sort((a, b) => b.registeredAt.compareTo(a.registeredAt));
  }

  List<AccountProfile> _approvedUsers(List<AccountProfile> accounts) {
    return accounts.where((user) => user.isApproved).toList()..sort((a, b) => b.registeredAt.compareTo(a.registeredAt));
  }

  Future<void> _approve(AccountProfile user) async {
    if (_busyAccountId != null) return;
    setState(() => _busyAccountId = user.id);
    try {
      await widget.access.approve(user.id);
      if (!mounted || !widget.access.isOpen) return;
      _message('${user.fullName}${AccountStrings.approved}');
      _tabController.animateTo(1);
    } on AccountException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message(AccountStrings.couldNotApproveThisAccount);
    } finally {
      if (mounted) setState(() => _busyAccountId = null);
    }
  }

  Future<void> _reject(AccountProfile user) async {
    if (_busyAccountId != null) return;
    setState(() => _busyAccountId = user.id);
    try {
      await widget.access.reject(user.id);
      if (mounted) _message('${user.fullName}${AccountStrings.declinedTheAccountCanBeReviewedAgain}');
    } on AccountException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message(AccountStrings.couldNotDeclineThisAccount);
    } finally {
      if (mounted) setState(() => _busyAccountId = null);
    }
  }

  Future<void> _resetPin(AccountProfile user) async {
    if (_busyAccountId != null) return;
    var pin = StringTokens.empty;
    var confirmation = StringTokens.empty;
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(AppConfig.pinLength)];
    final newPin = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text(AccountStrings.resetAccountPin),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${AccountStrings.have}${user.fullName}${AccountStrings.enterANewFourDigitPin}'),
              TextField(
                obscureText: true,
                inputFormatters: digits,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: AccountStrings.newPin),
                onChanged: (value) => update(() => pin = value),
              ),
              TextField(
                obscureText: true,
                inputFormatters: digits,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: AccountStrings.confirmPin),
                onChanged: (value) => update(() => confirmation = value),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text(AccountStrings.cancel)),
            FilledButton(
              onPressed: pin.length == AppConfig.pinLength && pin == confirmation ? () => Navigator.pop(context, pin) : null,
              child: const Text(AccountStrings.resetPin),
            ),
          ],
        ),
      ),
    );
    if (newPin == null || !mounted || _busyAccountId != null) return;
    setState(() => _busyAccountId = user.id);
    try {
      try {
        await widget.access.resetPin(user.id, newPin);
      } on CredentialException catch (error) {
        if (!mounted || !widget.access.isOpen) return;
        if (!error.canRecover) rethrow;
        final recover = await _confirmRecovery(user, error);
        if (!recover || !mounted || !widget.access.isOpen) return;
        await widget.access.resetPin(user.id, newPin, recover: true);
      }
      if (mounted && widget.access.isOpen) _message('${AccountStrings.pinUpdatedFor}${user.fullName}${StringTokens.period}');
    } on CredentialException catch (error) {
      if (mounted && widget.access.isOpen) _message(error.message);
    } on AccountException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message(AccountStrings.couldNotResetThePin);
    } finally {
      if (mounted) setState(() => _busyAccountId = null);
    }
  }

  Future<bool> _confirmRecovery(AccountProfile user, CredentialException error) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(AccountStrings.recoverAccountPin),
            content: Text(
              '${error.message}${AccountStrings.verifyTheIdentityOf}${user.fullName}${StringTokens.spaceOpenParen}${user.email}${AccountStrings.beforeContinuing}${AccountStrings.recoverySetsANewPinForThis}',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AccountStrings.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text(AccountStrings.recoverPin)),
            ],
          ),
        ) ??
        false;
  }

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildApprovedTab(List<AccountProfile> approved) {
    return approved.isEmpty
        ? const _EmptyState(icon: Icons.people_outline, message: AccountStrings.noApprovedUsersYet)
        : ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: approved.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _ApprovedCard(user: approved[i], onResetPin: () => _resetPin(approved[i])),
          );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.access.accounts;
    final pending = _pendingUsers(accounts);
    final approved = _approvedUsers(accounts);
    final rejected = accounts.where((user) => user.isRejected).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          AccountStrings.adminPanel,
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.brandBlue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.brandBlue,
          tabs: [
            Tab(text: '${AccountStrings.pendingCountPrefix}${pending.length}${StringTokens.closeParen}'),
            Tab(text: '${AccountStrings.approvedCountPrefix}${approved.length}${StringTokens.closeParen}'),
            Tab(text: '${AccountStrings.declined}${rejected.length}${StringTokens.closeParen}'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          pending.isEmpty
              ? const _EmptyState(icon: Icons.check_circle_outline, message: AccountStrings.noPendingRegistrations)
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: pending.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _PendingCard(
                    user: pending[i],
                    isBusy: _busyAccountId == pending[i].id,
                    onApprove: () => _approve(pending[i]),
                    onReject: () => _reject(pending[i]),
                  ),
                ),
          _buildApprovedTab(approved),
          rejected.isEmpty
              ? const _EmptyState(icon: Icons.person_off_outlined, message: AccountStrings.noDeclinedRegistrations)
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: rejected.length,
                  itemBuilder: (context, index) {
                    final user = rejected[index];
                    return ListTile(
                      title: Text(user.fullName),
                      subtitle: Text(user.email),
                      trailing: TextButton(
                        onPressed: _busyAccountId == null ? () => _approve(user) : null,
                        child: const Text(AccountStrings.approve),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final AccountProfile user;
  final bool isBusy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingCard({required this.user, required this.isBusy, required this.onApprove, required this.onReject});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFBBF24).withOpacity(0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: const Color(0xFFFBBF24).withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.person, color: Color(0xFFF59E0B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
                    ),
                    Text(user.email, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBBF24).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  AccountStrings.pending,
                  style: TextStyle(color: Color(0xFFF59E0B), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Tag(Icons.location_city_outlined, user.city.isNotEmpty ? user.city : AccountStrings.nA),
              _Tag(Icons.calendar_today_outlined, _formatDate(user.registeredAt)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red[400],
                      side: BorderSide(color: Colors.red[300]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text(AccountStrings.reject, style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: isBusy ? null : onApprove,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(AccountStrings.approve, style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApprovedCard extends StatelessWidget {
  final AccountProfile user;

  final VoidCallback onResetPin;

  const _ApprovedCard({required this.user, required this.onResetPin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.person, color: Color(0xFF10B981)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
                ),
                Text(user.email, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [_Tag(Icons.location_city_outlined, user.city.isNotEmpty ? user.city : AccountStrings.nA)],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AccountStrings.resetPin,
            onPressed: onResetPin,
            icon: const Icon(Icons.lock_reset_rounded, color: AppColors.brandBlue),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Tag(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.grey[400]),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey[400], fontSize: 16)),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = [AccountStrings.jan, AccountStrings.feb, AccountStrings.mar, AccountStrings.apr, AccountStrings.may, AccountStrings.jun, AccountStrings.jul, AccountStrings.aug, AccountStrings.sep, AccountStrings.oct, AccountStrings.nov, AccountStrings.dec];
  return '${months[date.month - 1]}${StringTokens.space}${date.day}${StringTokens.commaSpace}${date.year}';
}
