import 'package:prize_bond_checking_app/config/strings/account_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:prize_bond_checking_app/config/app_config.dart';
import 'package:prize_bond_checking_app/config/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prize_bond_checking_app/screens/auth/landing_screen.dart';
import 'package:prize_bond_checking_app/screens/auth/pending_approval_screen.dart';
import 'package:prize_bond_checking_app/services/account_credentials.dart';
import 'package:prize_bond_checking_app/services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();

  bool _obscurePin = true;
  bool _obscureConfirmPin = true;
  bool _acceptTerms = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(AccountStrings.pleaseAcceptTermsAndConditions),
          backgroundColor: Colors.red[400],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final registration = await AuthService.registerUser(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        mobile: _mobileController.text,
        email: _emailController.text,
        pin: _pinController.text,
        address: _addressController.text,
        city: _cityController.text,
      );
      if (!mounted) return;
      final account = registration.account;
      if (!registration.selectionSaved) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(AccountStrings.accountCreatedSignInWithYourRegistered)));
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute<void>(builder: (_) => const LandingScreen()), (_) => false);
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PendingApprovalScreen(accountId: account.id, email: account.email),
        ),
      );
    } on CredentialException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } on AccountException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(AccountStrings.couldNotRegisterPleaseTryAgain)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.grey[500]),
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.brandBlue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red[300]!),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red[300]!, width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
      labelStyle: TextStyle(color: Colors.grey[500]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          AccountStrings.createAccount,
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AccountStrings.fillInYourDetailsToRegister, style: TextStyle(fontSize: 15, color: Colors.grey[500])),
                const SizedBox(height: 28),

                const _SectionLabel(label: AccountStrings.personalInformation),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _firstNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _dec(AccountStrings.firstName, Icons.person_outline),
                  validator: (v) => v!.trim().isEmpty ? AccountStrings.enterYourFirstName : null,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _lastNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _dec(AccountStrings.lastName, Icons.person_outline),
                  validator: (v) => v!.trim().isEmpty ? AccountStrings.enterYourLastName : null,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  decoration: _dec(AccountStrings.mobileNo, Icons.phone_outlined).copyWith(
                    prefixText: AccountStrings.pakistanDialCodeWithSpace,
                    prefixStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
                    counterText: StringTokens.empty,
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? StringTokens.empty;

                    if (value.isEmpty) {
                      return AccountStrings.enterYourMobileNumber;
                    }

                    if (!RegExp(AccountStrings.mobileNumberPattern).hasMatch(value)) {
                      return AccountStrings.enterAValidPakistaniMobileNumber;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _dec(AccountStrings.email, Icons.email_outlined),
                  validator: (v) {
                    if (v!.isEmpty) return AccountStrings.enterYourEmail;
                    if (!v.contains(StringTokens.atSign) || !v.contains(StringTokens.period)) return AccountStrings.enterAValidEmail;
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                const _SectionLabel(label: AccountStrings.securityPin),
                const SizedBox(height: 6),
                Text(
                  '${AccountStrings.youWillEnterThis}${AppConfig.pinLength}${AccountStrings.digitPinEveryTimeYouOpenThe}',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _pinController,
                  obscureText: _obscurePin,
                  keyboardType: TextInputType.number,
                  maxLength: AppConfig.pinLength,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _dec(
                    '${AccountStrings.pin}${AppConfig.pinLength}${AccountStrings.digits}',
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: Colors.grey[400],
                      ),
                      onPressed: () => setState(() => _obscurePin = !_obscurePin),
                    ),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return '${AccountStrings.enterA}${AppConfig.pinLength}${AccountStrings.digitPin}';
                    if (v.length < AppConfig.pinLength) return '${AccountStrings.pinMustBe}${AppConfig.pinLength}${AccountStrings.digits2}';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _confirmPinController,
                  obscureText: _obscureConfirmPin,
                  keyboardType: TextInputType.number,
                  maxLength: AppConfig.pinLength,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _dec(
                    AccountStrings.confirmPin,
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscureConfirmPin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: Colors.grey[400],
                      ),
                      onPressed: () => setState(() => _obscureConfirmPin = !_obscureConfirmPin),
                    ),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return AccountStrings.confirmYourPin;
                    if (v != _pinController.text) return AccountStrings.pinsDoNotMatch;
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                const _SectionLabel(label: AccountStrings.addressDetails),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _addressController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: _dec(AccountStrings.address, Icons.home_outlined),
                  validator: (v) => v!.trim().isEmpty ? AccountStrings.enterYourAddress : null,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _cityController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _dec(AccountStrings.city, Icons.location_city_outlined),
                  validator: (v) => v!.trim().isEmpty ? AccountStrings.enterYourCity : null,
                ),
                const SizedBox(height: 28),

                GestureDetector(
                  onTap: () => setState(() => _acceptTerms = !_acceptTerms),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: _acceptTerms ? AppColors.brandBlue : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _acceptTerms ? AppColors.brandBlue : const Color(0xFFD1D5DB), width: 1.5),
                        ),
                        child: _acceptTerms ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                            children: const [
                              TextSpan(text: AccountStrings.iAcceptThe),
                              TextSpan(
                                text: AccountStrings.termsConditions,
                                style: TextStyle(color: AppColors.brandBlue, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                          )
                        : const Text(AccountStrings.register, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(color: AppColors.brandBlue, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}
