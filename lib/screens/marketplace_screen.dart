import 'package:prize_bond_checking_app/config/strings/marketplace_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';
import 'package:prize_bond_checking_app/services/marketplace_service.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  late final _marketplace = MarketplaceService();
  late final _account = AuthService.requireStorage();
  final _removing = <String>{};

  bool get _active => mounted && AuthService.canUseStorage(_account);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const Text(MarketplaceStrings.marketplace, style: TextStyle(color: AppColors.textPrimary)),
      ),
      body: ListenableBuilder(
        listenable: _marketplace.changes,
        builder: (context, _) {
          final listings = _marketplace.listings(_account);
          return listings.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: listings.length,
                  itemBuilder: (context, index) => _buildListingCard(listings[index]),
                );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showPostListingDialog,
        backgroundColor: AppColors.brandBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(MarketplaceStrings.postListing, style: TextStyle(color: Colors.white)),
      ),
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
            child: const Icon(Icons.storefront_outlined, size: 64, color: AppColors.brandBlue),
          ),
          const SizedBox(height: 24),
          const Text(
            MarketplaceStrings.noListingsYet,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            MarketplaceStrings.beTheFirstToPostAPrize,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildListingCard(MarketplaceListing listing) {
    final initials = listing.sellerName.isNotEmpty ? listing.sellerName[0].toUpperCase() : StringTokens.questionMark;
    final postedAgo = _timeAgo(listing.postedDate);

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
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [AppColors.brandBlue, AppColors.brandPurple]),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.sellerName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              listing.location,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(postedAgo, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.blueTint, Color(0xFFFAF5FF)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(MarketplaceStrings.denomination, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(
                              listing.denomination,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(MarketplaceStrings.quantity, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(
                              '${listing.quantity}${MarketplaceStrings.bonds}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(MarketplaceStrings.askingPrice, style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      ),
                      Flexible(
                        child: Text(
                          '${MarketplaceStrings.rupeesPrefix}${listing.price.toStringAsFixed(2)}',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showContactDialog(listing),
                    icon: const Icon(Icons.contact_page_outlined, size: 18),
                    label: const Text(MarketplaceStrings.contactSeller),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (listing.canRemove) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: MarketplaceStrings.removeListing,
                    onPressed: _removing.contains(listing.id) ? null : () => _removeListing(listing),
                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFEF2F2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showContactDialog(MarketplaceListing listing) async {
    if (!_active) return;
    final number = listing.sellerPhone;
    final target = await showDialog<Uri>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(MarketplaceStrings.contactSeller),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(listing.sellerName),
            const SizedBox(height: 12),
            if (number.isEmpty)
              const Text(MarketplaceStrings.theSellerDidNotIncludeAPhone)
            else ...[
              Text('${MarketplaceStrings.pakistanDialCodeWithSpace}$number'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, Uri(scheme: MarketplaceStrings.tel, path: '${MarketplaceStrings.pakistanDialCode}$number')),
                icon: const Icon(Icons.call_rounded),
                label: const Text(MarketplaceStrings.callSeller),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, Uri.https(MarketplaceStrings.waMe, '${MarketplaceStrings.pakistanPhonePathPrefix}$number')),
                icon: const Icon(Icons.chat_rounded),
                label: const Text(MarketplaceStrings.whatsApp),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text(MarketplaceStrings.close))],
      ),
    );
    if (target == null || !_active) return;
    var launched = false;
    try {
      launched = await launchUrl(target, mode: LaunchMode.externalApplication);
    } catch (_) {
      // The device can decline the request or have no matching app.
    }
    if (!launched) _showMessage(MarketplaceStrings.couldNotOpenTheContactAppOn);
  }

  Future<void> _removeListing(MarketplaceListing listing) async {
    if (!_active || _removing.contains(listing.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(MarketplaceStrings.removeListingTitle),
        content: const Text(MarketplaceStrings.removeThisListingFromTheMarketplace),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(MarketplaceStrings.cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(MarketplaceStrings.remove, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || !_active || _removing.contains(listing.id)) return;
    setState(() => _removing.add(listing.id));
    try {
      await _marketplace.remove(_account, listing.id);
      _showMessage(MarketplaceStrings.listingRemoved);
    } on MarketplaceException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage(MarketplaceStrings.couldNotRemoveTheListingPleaseTry);
    } finally {
      if (mounted) setState(() => _removing.remove(listing.id));
    }
  }

  Future<void> _showPostListingDialog() async {
    if (!_active) return;
    final posted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PostListingDialog(marketplace: _marketplace, account: _account),
    );
    if (posted == true) _showMessage(MarketplaceStrings.listingPostedSuccessfully);
  }

  void _showMessage(String message) {
    if (_active) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return MarketplaceStrings.justNow;
    if (diff.inMinutes < 60) return '${diff.inMinutes}${MarketplaceStrings.mAgo}';
    if (diff.inHours < 24) return '${diff.inHours}${MarketplaceStrings.hAgo}';
    if (diff.inDays == 1) return MarketplaceStrings.yesterday;
    return '${diff.inDays}${MarketplaceStrings.dAgo}';
  }
}

class _PostListingDialog extends StatefulWidget {
  const _PostListingDialog({required this.marketplace, required this.account});

  final MarketplaceService marketplace;
  final AccountStorage account;

  @override
  State<_PostListingDialog> createState() => _PostListingDialogState();
}

class _PostListingDialogState extends State<_PostListingDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  String _denomination = AppConfig.defaultDenomination;
  bool _posting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_posting || !AuthService.canUseStorage(widget.account)) return;
    setState(() {
      _posting = true;
      _error = null;
    });
    try {
      await widget.marketplace.post(
        widget.account,
        name: _name.text,
        phone: _phone.text,
        location: _location.text,
        denomination: _denomination,
        quantity: _quantity.text,
        price: _price.text,
      );
      if (mounted && AuthService.canUseStorage(widget.account)) Navigator.pop(context, true);
    } on MarketplaceException catch (error) {
      _postFailed(error.message);
    } catch (_) {
      _postFailed(MarketplaceStrings.couldNotPostTheListingYourDraft);
    }
  }

  void _postFailed(String message) {
    if (!mounted || !AuthService.canUseStorage(widget.account)) return;
    setState(() {
      _posting = false;
      _error = message;
    });
  }

  InputDecoration _field(String label, [IconData? icon]) => InputDecoration(
    labelText: label,
    prefixIcon: icon == null ? null : Icon(icon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_posting,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(MarketplaceStrings.postNewListing),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(MarketplaceStrings.signedInAccountsOnThisDeviceCan),
            const SizedBox(height: 12),
            TextField(controller: _name, enabled: !_posting, decoration: _field(MarketplaceStrings.yourName, Icons.person_outline)),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !_posting,
              keyboardType: TextInputType.phone,
              decoration: _field(MarketplaceStrings.phoneNumberOptional, Icons.phone_outlined),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _location,
              enabled: !_posting,
              decoration: _field(MarketplaceStrings.cityLocation, Icons.location_on_outlined),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _denomination,
              isExpanded: true,
              decoration: _field(MarketplaceStrings.denomination),
              items: AppConfig.denominations
                  .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: _posting ? null : (value) => _denomination = value ?? _denomination,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quantity,
              enabled: !_posting,
              keyboardType: TextInputType.number,
              decoration: _field(MarketplaceStrings.quantity),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _price,
              enabled: !_posting,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: _field(MarketplaceStrings.askingPricePerBondRs),
            ),
          ],
        ),
        actions: [
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          TextButton(onPressed: _posting ? null : () => Navigator.pop(context), child: const Text(MarketplaceStrings.cancel)),
          ElevatedButton(
            onPressed: _posting ? null : _post,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandBlue),
            child: Text(_posting ? MarketplaceStrings.posting : MarketplaceStrings.postListing, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
