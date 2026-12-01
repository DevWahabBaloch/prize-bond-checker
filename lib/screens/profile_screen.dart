import 'dart:io';
import 'package:prize_bond_checking_app/config/strings/profile_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:prize_bond_checking_app/models/bond_model.dart';
import 'package:prize_bond_checking_app/models/check_record_model.dart';
import 'package:prize_bond_checking_app/screens/check_history_screen.dart';
import 'package:prize_bond_checking_app/screens/my_bonds_screen.dart';
import 'package:prize_bond_checking_app/screens/history_screen.dart';
import 'package:prize_bond_checking_app/screens/auth/landing_screen.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/services/draw_reminder_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _storage = AuthService.requireStorage();

  bool notificationsEnabled = true;
  bool winAlertsEnabled = true;
  bool drawRemindersEnabled = true;
  bool marketplaceAlertsEnabled = false;
  bool _savingNotificationPreference = false;
  bool _notificationPreferencesLoaded = false;

  String _userName = ProfileStrings.user;
  String _email = StringTokens.empty;
  String _phone = StringTokens.empty;
  String _city = StringTokens.empty;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    _loadUserProfile();
    await _loadNotifPrefs();
  }

  void _loadUserProfile() {
    final profile = AuthService.profile(_storage);
    if (mounted) {
      setState(() {
        _userName = profile.fullName;
        _email = profile.email;
        _phone = profile.mobile;
        _city = profile.city;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNotifPrefs() async {
    final Map<String, bool> prefs;
    try {
      prefs = await AuthService.getAllNotifPrefs(_storage);
    } on AccountException {
      return;
    }
    if (mounted && AuthService.canUseStorage(_storage)) {
      setState(() {
        notificationsEnabled = prefs[ProfileStrings.all] ?? true;
        winAlertsEnabled = prefs[ProfileStrings.win] ?? true;
        drawRemindersEnabled = prefs[ProfileStrings.draw] ?? true;
        marketplaceAlertsEnabled = prefs[ProfileStrings.marketplace] ?? false;
        _notificationPreferencesLoaded = true;
      });
    }
  }

  Future<void> _saveNotifPref(String key, bool value) async {
    if (!_notificationPreferencesLoaded || _savingNotificationPreference || !AuthService.canUseStorage(_storage)) return;
    setState(() => _savingNotificationPreference = true);
    try {
      await AuthService.setNotifPref(_storage, key, value);
      await _loadNotifPrefs();
      if ((key == ProfileStrings.all || key == ProfileStrings.draw) && AuthService.canUseStorage(_storage)) {
        final reconciled = await DrawReminderService().reconcile(_storage);
        if (!reconciled && mounted && AuthService.canUseStorage(_storage)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(ProfileStrings.preferenceSavedCouldNotConfirmPendingReminders),
            ),
          );
        }
      }
    } on AccountException catch (error) {
      if (mounted && AuthService.canUseStorage(_storage)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _savingNotificationPreference = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.brandBlue))
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildProfileCard(),
                  const SizedBox(height: 20),
                  _buildStatsSection(),
                  const SizedBox(height: 20),
                  _buildMenuSection(),
                  const SizedBox(height: 20),
                  _buildNotificationSettings(),
                  const SizedBox(height: 20),
                  _buildLogoutButton(),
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
      ),
      padding: const EdgeInsets.all(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 25),
        child: Row(
          children: [
            const Icon(Icons.person_rounded, color: Colors.white, size: 28),
            const SizedBox(width: 12),
            const Text(
              ProfileStrings.myProfile,
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: _showEditProfileDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    final initials = _userName.isNotEmpty ? _userName.substring(0, 1).toUpperCase() : ProfileStrings.u;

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
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppColors.brandBlue.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8)),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _userName,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(_email, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 16, color: AppColors.brandBlue),
                  SizedBox(width: 4),
                  Text(
                    ProfileStrings.verifiedAccount,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.brandBlue),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildInfoTile(icon: Icons.phone, label: ProfileStrings.phone, value: _phone),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInfoTile(icon: Icons.location_on, label: ProfileStrings.city, value: _city),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile({required IconData icon, required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.brandBlue),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return ValueListenableBuilder(
      valueListenable: _storage.bonds,
      builder: (context, PrivateRecords<Bond> bondsBox, _) {
        return ValueListenableBuilder(
          valueListenable: _storage.history,
          builder: (context, PrivateRecords<CheckRecord> checksBox, _) {
            final savedBonds = bondsBox.length;
            final checks = checksBox.length;
            final wins = bondsBox.values.where((b) => b.status == ProfileStrings.won).length;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.blueTint, Color(0xFFFAF5FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      ProfileStrings.myStatistics,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildStatCard('$savedBonds', ProfileStrings.savedBonds, Icons.bookmark)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatCard('$checks', ProfileStrings.checks, Icons.search)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatCard('$wins', ProfileStrings.wins, Icons.emoji_events)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(String count, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: AppColors.brandBlue),
          const SizedBox(height: 8),
          Text(
            count,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            _buildMenuItem(
              icon: Icons.bookmark_rounded,
              title: ProfileStrings.mySavedBonds,
              subtitle: ProfileStrings.viewAndManageYourBonds,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyBondsScreen())),
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.history_rounded,
              title: ProfileStrings.drawHistory,
              subtitle: ProfileStrings.browsePastAndUpcomingDraws,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.manage_search_rounded,
              title: ProfileStrings.checkHistory,
              subtitle: ProfileStrings.viewAllYourPastBondChecks,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckHistoryScreen())),
            ),
            _buildDivider(),
            _buildMenuItem(
              icon: Icons.download_done_rounded,
              title: ProfileStrings.downloadedResults,
              subtitle: ProfileStrings.offlineDrawListsSavedOnDevice,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DownloadedResultsScreen())),
            ),
            _buildDivider(),

            _buildMenuItem(
              icon: Icons.info_outline_rounded,
              title: ProfileStrings.aboutThisApp,
              subtitle: ProfileStrings.dataDisclaimerVersionInfo,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text(AppConfig.appName),
                      content: const Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ProfileStrings.dataNoticeDrawDataIsSimulatedFor,
                          ),
                          SizedBox(height: 16),
                          Text(
                            ProfileStrings.supervisorSaeedNasirInstitutionVirtualUniversity,
                            style: TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text(ProfileStrings.ok))],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF9CA3AF)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationSettings() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.notifications_rounded, color: AppColors.brandBlue, size: 24),
                SizedBox(width: 12),
                Text(
                  ProfileStrings.deviceNotifications,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildSwitchTile(
              title: ProfileStrings.allDeviceAlerts,
              subtitle: ProfileStrings.inAppInboxNoticesAreStillRecorded,
              value: notificationsEnabled,
              onChanged: (value) => _saveNotifPref(ProfileStrings.all, value),
              enabled: _notificationPreferencesLoaded && !_savingNotificationPreference,
            ),
            const SizedBox(height: 12),
            _buildSwitchTile(
              title: ProfileStrings.winAlerts,
              subtitle: ProfileStrings.deviceAlertsForMatchingBonds,
              value: winAlertsEnabled,
              onChanged: (value) => _saveNotifPref(ProfileStrings.win, value),
              enabled: _notificationPreferencesLoaded && notificationsEnabled && !_savingNotificationPreference,
            ),
            const SizedBox(height: 12),
            _buildSwitchTile(
              title: ProfileStrings.drawAlertsAndReminders,
              subtitle: ProfileStrings.deviceAlertsForSampleDrawsResultsAnd,
              value: drawRemindersEnabled,
              onChanged: (value) => _saveNotifPref(ProfileStrings.draw, value),
              enabled: _notificationPreferencesLoaded && notificationsEnabled && !_savingNotificationPreference,
            ),
            const SizedBox(height: 12),
            _buildSwitchTile(
              title: ProfileStrings.marketplaceAlerts,
              subtitle: ProfileStrings.unavailableInTheOfflineDemo,
              value: marketplaceAlertsEnabled,
              onChanged: null,
              enabled: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool enabled = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: enabled ? AppColors.textPrimary : const Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: enabled ? AppColors.textSecondary : const Color(0xFF9CA3AF)),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: enabled ? onChanged : null, activeColor: AppColors.brandBlue),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _showLogoutDialog,
          icon: const Icon(Icons.logout_rounded),
          label: const Text(ProfileStrings.logout),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: AppColors.border),
    );
  }

  Future<void> _showEditProfileDialog() async {
    var name = _userName;
    var email = _email;
    var phone = _phone;
    var city = _city;
    String? error;
    var saving = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(ProfileStrings.editProfile),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _profileField(ProfileStrings.fullName, Icons.person, name, (value) => name = value),
                const SizedBox(height: 16),
                _profileField(ProfileStrings.email, Icons.email, email, (value) => email = value),
                const SizedBox(height: 16),
                _profileField(ProfileStrings.phone, Icons.phone, phone, (value) => phone = value),
                const SizedBox(height: 16),
                _profileField(ProfileStrings.city, Icons.location_on, city, (value) => city = value),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text(ProfileStrings.cancel)),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      update(() => saving = true);
                      try {
                        await AuthService.saveUserProfile(storage: _storage, email: email, name: name, city: city, phone: phone);
                        if (context.mounted && AuthService.canUseStorage(_storage)) Navigator.pop(context, true);
                      } on AccountException catch (failure) {
                        if (context.mounted) update(() => error = failure.message);
                      } catch (_) {
                        if (context.mounted) update(() => error = ProfileStrings.couldNotSaveTheseChanges);
                      } finally {
                        if (context.mounted) update(() => saving = false);
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(ProfileStrings.save, style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
    if (updated == true && mounted && AuthService.canUseStorage(_storage)) {
      _loadUserProfile();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(ProfileStrings.profileUpdatedSuccessfully)));
    }
  }

  Widget _profileField(String label, IconData icon, String value, ValueChanged<String> onChanged) {
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: Icon(icon),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(ProfileStrings.logout),
        content: const Text(ProfileStrings.areYouSureYouWantToLogout),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(ProfileStrings.cancel)),
          ElevatedButton(
            onPressed: () async {
              try {
                await AuthService.logout();
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(content: Text(ProfileStrings.signedOutTheAccountMayStillBe)),
                  );
                }
              }
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  this.context,
                  MaterialPageRoute(builder: (_) => const LandingScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(ProfileStrings.logout, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class DownloadedResultsScreen extends StatefulWidget {
  const DownloadedResultsScreen({super.key});

  @override
  State<DownloadedResultsScreen> createState() => _DownloadedResultsScreenState();
}

class _DownloadedResultsScreenState extends State<DownloadedResultsScreen> {
  List<File> _pdfFiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    final all = dir.listSync();
    final pdfs = all.whereType<File>().where((f) => f.path.endsWith(ProfileStrings.pdf)).toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (mounted) {
      setState(() {
        _pdfFiles = pdfs;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteFile(File file) async {
    await file.delete();
    await _loadFiles();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(ProfileStrings.fileDeleted), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating),
      );
    }
  }

  String _friendlyName(File file) {
    final name = file.uri.pathSegments.last.replaceAll(ProfileStrings.pdf, StringTokens.empty);
    return name.replaceAll(ProfileStrings.reportFilePrefix, ProfileStrings.drawNumberPrefix).replaceAll(StringTokens.doubleUnderscore, StringTokens.space).replaceAll(StringTokens.underscore, StringTokens.bulletSeparator).replaceAll(ProfileStrings.rs, ProfileStrings.rupeesPrefix);
  }

  String _fileSize(File file) {
    final bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes${ProfileStrings.b}';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}${ProfileStrings.kb}';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}${ProfileStrings.mb}';
  }

  String _savedOn(File file) {
    final dt = file.lastModifiedSync();
    return '${dt.day}${StringTokens.slash}${dt.month}${StringTokens.slash}${dt.year}${StringTokens.doubleSpace}${dt.hour.toString().padLeft(2, ProfileStrings.digitZero)}${StringTokens.colon}${dt.minute.toString().padLeft(2, ProfileStrings.digitZero)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.brandBlue))
                : _pdfFiles.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadFiles,
                    color: AppColors.brandBlue,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _pdfFiles.length,
                      itemBuilder: (context, index) => _buildFileCard(_pdfFiles[index]),
                    ),
                  ),
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(8, 50, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const Expanded(
                child: Text(
                  ProfileStrings.downloadedResults,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.offline_pin, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${_pdfFiles.length}${ProfileStrings.file}${_pdfFiles.length != 1 ? ProfileStrings.s : StringTokens.empty}${ProfileStrings.availableOffline}',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileCard(File file) {
    return Dismissible(
      key: Key(file.path),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(ProfileStrings.deleteFile),
            content: const Text(ProfileStrings.removeThisPdfFromYourDevice),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(ProfileStrings.cancel)),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                child: const Text(ProfileStrings.delete, style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => _deleteFile(file),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => OpenFile.open(file.path),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.error, Color(0xFFDC2626)]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text(
                        ProfileStrings.pdf2,
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _friendlyName(file),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 12, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(_savedOn(file), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(width: 12),
                            const Icon(Icons.storage, size: 12, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(_fileSize(file), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(8)),
                          child: const Text(
                            ProfileStrings.availableOfflineWithCheck,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF059669)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_new, size: 18, color: AppColors.brandBlue),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.blueTint, Color(0xFFF5F3FF)]),
              borderRadius: BorderRadius.circular(45),
            ),
            child: const Icon(Icons.download_outlined, size: 44, color: AppColors.brandPurple),
          ),
          const SizedBox(height: 20),
          const Text(
            ProfileStrings.noDownloadsYet,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              ProfileStrings.downloadDrawResultPdfsFromDrawHistory,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
            icon: const Icon(Icons.history_rounded),
            label: const Text(ProfileStrings.goToDrawHistory),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
