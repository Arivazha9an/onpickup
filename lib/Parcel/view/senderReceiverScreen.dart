// lib/screens/parcel/s5_sender_receiver_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:onpick/Parcel/view/parcelModel.dart';
import 'package:onpick/Parcel/view/parcelTypeWeightScreen.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../controller/parcelController.dart';

class SenderReceiverScreen extends StatefulWidget {
  const SenderReceiverScreen({super.key});

  @override
  State<SenderReceiverScreen> createState() => _SenderReceiverScreenState();
}

class _SenderReceiverScreenState extends State<SenderReceiverScreen> {
  final _formKey             = GlobalKey<FormState>();
  final _senderNameCtrl      = TextEditingController();
  final _senderPhoneCtrl     = TextEditingController();
  final _receiverNameCtrl    = TextEditingController();
  final _receiverPhoneCtrl   = TextEditingController();
  final ctrl = Get.find<ParcelController>();

  String _senderCountryCode   = '+1';
  String _receiverCountryCode = '+1';
  String? _senderPhoneError;
  String? _receiverPhoneError;

  @override
  void dispose() {
    _senderNameCtrl.dispose();
    _senderPhoneCtrl.dispose();
    _receiverNameCtrl.dispose();
    _receiverPhoneCtrl.dispose();
    super.dispose();
  }

  void _continue() {
    setState(() {
      _senderPhoneError   = null;
      _receiverPhoneError = null;
    });
    if (!_formKey.currentState!.validate()) return;

    ctrl.setSenderReceiver(SenderReceiverDetails(
      senderName:    _senderNameCtrl.text.trim(),
      senderPhone:   '$_senderCountryCode${_senderPhoneCtrl.text.trim()}',
      receiverName:  _receiverNameCtrl.text.trim(),
      receiverPhone: '$_receiverCountryCode${_receiverPhoneCtrl.text.trim()}',
    ));
    Get.to(() => const ParcelTypeWeightScreen());
  }

  @override
  Widget build(BuildContext context) {
    // ── Theme-aware colors (login screen மாதிரியே) ──
    final theme     = Theme.of(context);
    final isDark    = theme.brightness == Brightness.dark;
    final bg        = theme.scaffoldBackgroundColor;
    final cardBg    = isDark ? const Color(0xFF1C1E21) : Colors.white;
    final border    = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.10);
    final t1        = theme.colorScheme.onSurface;
    final t2        = theme.colorScheme.onSurface.withOpacity(0.5);
    final inputText = isDark ? Colors.white : Colors.black87;
    final hintText  = isDark ? Colors.white.withOpacity(0.4) : Colors.black38;
    final fillColor = isDark ? const Color(0xFF2A2C2F) : const Color(0xFFF5F5F7);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          'Contact Details',
          style: TextStyle(color: t1, fontWeight: FontWeight.w600, fontSize: 17),
        ),
        backgroundColor: cardBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: t1),
          onPressed: () => Get.back(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: isDark
                ? Colors.white.withOpacity(0.07)
                : Colors.black.withOpacity(0.07),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Sender Section ─────────────────────
              _SectionCard(
                title: 'Sender Details',
                icon: Icons.person_outline,
                color: kPrimaryColor,
                cardBg: cardBg,
                border: border,
                t1: t1,
                children: [
                  _FormField(
                    controller: _senderNameCtrl,
                    label: 'Sender Name',
                    hint: 'Your full name',
                    icon: Icons.person,
                    fillColor: fillColor,
                    border: border,
                    inputText: inputText,
                    hintText: hintText,
                    t2: t2,
                    validator: (v) =>
                    v!.trim().isEmpty ? 'Enter sender name' : null,
                  ),
                  const SizedBox(height: 14),
                  _PhoneFormField(
                    controller: _senderPhoneCtrl,
                    label: 'Sender Phone',
                    errorText: _senderPhoneError,
                    fillColor: fillColor,
                    border: border,
                    inputText: inputText,
                    hintText: hintText,
                    t2: t2,
                    isDark: isDark,
                    onCountryChanged: (dialCode) =>
                        setState(() => _senderCountryCode = '+$dialCode'),
                    onChanged: (_) =>
                        setState(() => _senderPhoneError = null),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Receiver Section ───────────────────
              _SectionCard(
                title: 'Receiver Details',
                icon: Icons.person_pin_circle_outlined,
                color: kDropRed,
                cardBg: cardBg,
                border: border,
                t1: t1,
                children: [
                  _FormField(
                    controller: _receiverNameCtrl,
                    label: 'Receiver Name',
                    hint: 'Recipient full name',
                    icon: Icons.person,
                    fillColor: fillColor,
                    border: border,
                    inputText: inputText,
                    hintText: hintText,
                    t2: t2,
                    validator: (v) =>
                    v!.trim().isEmpty ? 'Enter receiver name' : null,
                  ),
                  const SizedBox(height: 14),
                  _PhoneFormField(
                    controller: _receiverPhoneCtrl,
                    label: 'Receiver Phone',
                    errorText: _receiverPhoneError,
                    fillColor: fillColor,
                    border: border,
                    inputText: inputText,
                    hintText: hintText,
                    t2: t2,
                    isDark: isDark,
                    onCountryChanged: (dialCode) =>
                        setState(() => _receiverCountryCode = '+$dialCode'),
                    onChanged: (_) =>
                        setState(() => _receiverPhoneError = null),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Info Banner ────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kPrimaryColor.withOpacity(isDark ? 0.12 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: kPrimaryColor.withOpacity(isDark ? 0.25 : 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: kPrimaryColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Driver will contact both parties to coordinate the delivery.',
                        style: TextStyle(fontSize: 12, color: t2),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // ── Continue Button ────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _continue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// Section Card — theme-aware
// ═══════════════════════════════════════════════════════
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Color cardBg;
  final Color border;
  final Color t1;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.cardBg,
    required this.border,
    required this.t1,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: t1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// Phone Field — IntlPhoneField + theme-aware
// ═══════════════════════════════════════════════════════
class _PhoneFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? errorText;
  final Color fillColor;
  final Color border;
  final Color inputText;
  final Color hintText;
  final Color t2;
  final bool isDark;
  final void Function(String dialCode) onCountryChanged;
  final void Function(dynamic) onChanged;

  const _PhoneFormField({
    required this.controller,
    required this.label,
    required this.fillColor,
    required this.border,
    required this.inputText,
    required this.hintText,
    required this.t2,
    required this.isDark,
    required this.onCountryChanged,
    required this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: t2,
          ),
        ),
        const SizedBox(height: 6),
        IntlPhoneField(
          controller: controller,
          initialCountryCode: 'JM',
          cursorColor: kPrimaryColor,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: inputText,
          ),
          dropdownTextStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: inputText,
          ),
          dropdownIcon: Icon(Icons.arrow_drop_down, color: inputText),
          decoration: InputDecoration(
            hintText: 'Mobile number',
            hintStyle: TextStyle(color: hintText, fontSize: 13),
            counterText: '',
            filled: true,
            fillColor: fillColor,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
              const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
          ),
          searchText: 'Search country',
          invalidNumberMessage: 'Invalid phone number',
          onChanged: onChanged,
          onCountryChanged: (country) => onCountryChanged(country.dialCode),
        ),

        // Manual error text
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 12),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════
// Text Form Field — theme-aware
// ═══════════════════════════════════════════════════════
class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final Color fillColor;
  final Color border;
  final Color inputText;
  final Color hintText;
  final Color t2;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  const _FormField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.fillColor,
    required this.border,
    required this.inputText,
    required this.hintText,
    required this.t2,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: t2,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          cursorColor: kPrimaryColor,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: inputText,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: hintText, fontSize: 13),
            prefixIcon: Icon(icon, color: t2, size: 18),
            filled: true,
            fillColor: fillColor,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
              const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}