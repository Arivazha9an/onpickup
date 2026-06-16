import 'package:flutter/material.dart';

/// MAIN PRIMARY
const Color kPrimaryColor = Color(0xFFFF7A00);
const Color iconColor = Color(0xFFFF7A00);

/// LOGIN / SIGNUP BUTTON
const Color kLoginBlue = Color(0xFFFF7A00);
const Color klightgrey = Color(0xFF949494);

/// SCREEN BACKGROUND
const Color kBackgroundColor = Color(0xFFF4F5F9);

/// TEXTFIELD BACKGROUND COLOR
const Color kTextFieldColor = Color(0xFFF2F3F7);

/// BUTTON & CONTAINER COLORS
const Color kButtonColor = kPrimaryColor;
const Color kButtonTextColor = Colors.white;
const Color kDisabledButtonColor = Color(0xFFD1D1D1);
const Color kCardColor = Colors.white;
const Color kContainerColor = Colors.white;
const Color kBorderColor = Color(0xFFE0E0E0);
const Color kDividerColor = Color(0xFFE0E0E0);

/// BASIC COLORS
const Color kBlack = Colors.black;
const Color kGrey = Color(0xFF6E6E6E);
const Color kWhite = Colors.white;

/// STATUS COLORS
const Color kErrorColor = Colors.red;
const Color kSuccessColor = Color(0xFF4CAF50);
const Color kWarningColor = Color(0xFFFFC107);


const Color kAmber = Color(0xFFFFA500);
const Color kGreen = Color(0xFF1E9B5E);
const Color kRed = Color(0xFFD94040);

// ─────────────────────────────────────────────────────────────────────────────
// APP COLORS HELPER
// ─────────────────────────────────────────────────────────────────────────────

class AppColors {
  final Color bg, sheet, card, surface, surface2, divider, stroke;
  final Color t1, t2, t3;

  const AppColors({
    required this.bg,
    required this.sheet,
    required this.card,
    required this.surface,
    required this.surface2,
    required this.divider,
    required this.stroke,
    required this.t1,
    required this.t2,
    required this.t3,
  });

  factory AppColors.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return const AppColors(
        bg: Color(0xFF0F1012),
        sheet: Color(0xFF161719),
        card: Color(0xFF1C1E21),
        surface: Color(0xFF222428),
        surface2: Color(0xFF292C31),
        divider: Color(0xFF2A2D32),
        stroke: Color(0xFF32363D),
        t1: Color(0xFFE8EAED),
        t2: Color(0xFF8E9199),
        t3: Color(0xFF555961),
      );
    } else {
      return const AppColors(
        bg: Color(0xFFF5F5F7),
        sheet: Color(0xFFFFFFFF),
        card: Color(0xFFFFFFFF),
        surface: Color(0xFFF0F0F2),
        surface2: Color(0xFFE8E8EC),
        divider: Color(0xFFE0E0E0),
        stroke: Color(0xFFD0D0D5),
        t1: Color(0xFF111111),
        t2: Color(0xFF555555),
        t3: Color(0xFF999999),
      );
    }
  }
}