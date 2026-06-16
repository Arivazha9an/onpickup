import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/network/app_config.dart';

import '../network/api_services.dart';

// ═══════════════════════════════════════════════════════════════
//  ThemeController  —  உங்கள் existing code, changes இல்லை
// ═══════════════════════════════════════════════════════════════
class ThemeController extends GetxController {
  /// 0 = System, 1 = Light, 2 = Dark
  final RxInt themeIndex = 1.obs; // ✅ default = Light

  @override
  void onInit() {
    super.onInit();
    _loadTheme();
  }

  void _loadTheme() {
    final savedTheme = AppConfig.pref.getInt("app_theme"); // ✅ null check
    if (savedTheme == null) {
      // First launch — default light
      themeIndex.value = 1;
      _applyTheme(1);
    } else {
      themeIndex.value = savedTheme;
      _applyTheme(savedTheme);
    }
  }

  void setTheme(int index) {
    themeIndex.value = index;
    AppConfig.pref.setInt("app_theme", index);
    _applyTheme(index);
  }

  void _applyTheme(int index) {
    if (index == 0) {
      Get.changeThemeMode(ThemeMode.system);
    } else if (index == 1) {
      Get.changeThemeMode(ThemeMode.light);
    } else {
      Get.changeThemeMode(ThemeMode.dark);
    }
  }

  bool get isDarkMode {
    if (themeIndex.value == 0) {
      return Get.isPlatformDarkMode;
    }
    return themeIndex.value == 2;
  }

  ThemeMode get themeMode {
    switch (themeIndex.value) {
      case 1:  return ThemeMode.light;
      case 2:  return ThemeMode.dark;
      default: return ThemeMode.system;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
//  FONT
// ═══════════════════════════════════════════════════════════════
const String _font = 'Geist';

// ═══════════════════════════════════════════════════════════════
//  LIGHT THEME
// ═══════════════════════════════════════════════════════════════
final ThemeData lightTheme = ThemeData(
  brightness:  Brightness.light,
  fontFamily:  _font,                        // ✅ Geist globally

  scaffoldBackgroundColor: const Color(0xFFF5F6FA),
  cardColor:               Colors.white,
  dividerColor:            const Color(0xFFE5E7EB),

  colorScheme: const ColorScheme.light(
    primary:        Color(0xFFFFA500),
    onPrimary:      Colors.white,
    secondary:      Color(0xFFFFA500),
    surface:        Colors.white,
    onSurface:      Color(0xFF111111),
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: Color(0xFF111111),
    elevation:       0,
    centerTitle:     true,
    titleTextStyle:  TextStyle(
      fontFamily:  _font,
      fontSize:    20,
      fontWeight:  FontWeight.w700,
      color:       Color(0xFF111111),
    ),
    iconTheme: IconThemeData(color: Color(0xFF111111)),
  ),

  textTheme: _buildTextTheme(const Color(0xFF111111)),

  inputDecorationTheme: InputDecorationTheme(
    filled:      true,
    fillColor:   Colors.white,
    hintStyle:   const TextStyle(
      fontFamily: _font,
      color:      Color(0xFF9CA3AF),
      fontWeight: FontWeight.w400,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFFFFA500), width: 1.5),
    ),
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFFFA500),
      foregroundColor: Colors.white,
      elevation:       0,
      textStyle: const TextStyle(
        fontFamily:  _font,
        fontWeight:  FontWeight.w600,
        fontSize:    16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  ),

  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF111111),
      side:            const BorderSide(color: Color(0xFFE5E7EB)),
      textStyle: const TextStyle(
        fontFamily:  _font,
        fontWeight:  FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  ),

  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor:      Colors.white,
    selectedItemColor:    Color(0xFF111111),
    unselectedItemColor:  Color(0xFF9CA3AF),
    selectedLabelStyle:   TextStyle(fontFamily: _font, fontWeight: FontWeight.w700),
    unselectedLabelStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w400),
  ),
);

// ═══════════════════════════════════════════════════════════════
//  DARK THEME
// ═══════════════════════════════════════════════════════════════
final ThemeData darkTheme = ThemeData(
  brightness:  Brightness.dark,
  fontFamily:  _font,                        // ✅ Geist globally

  scaffoldBackgroundColor: const Color(0xFF0F1012),
  cardColor:               const Color(0xFF1C1E21),
  dividerColor:            const Color(0xFF2A2D32),

  colorScheme: const ColorScheme.dark(
    primary:        Color(0xFFFFA500),
    onPrimary:      Colors.white,
    secondary:      Color(0xFFFFA500),
    surface:        Color(0xFF1C1E21),
    onSurface:      Color(0xFFE8EAED),
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF0F1012),
    foregroundColor: Color(0xFFE8EAED),
    elevation:       0,
    centerTitle:     true,
    titleTextStyle:  TextStyle(
      fontFamily:  _font,
      fontSize:    20,
      fontWeight:  FontWeight.w700,
      color:       Color(0xFFE8EAED),
    ),
    iconTheme: IconThemeData(color: Color(0xFFE8EAED)),
  ),

  textTheme: _buildTextTheme(const Color(0xFFE8EAED)),

  inputDecorationTheme: InputDecorationTheme(
    filled:    true,
    fillColor: const Color(0xFF1C1E21),
    hintStyle: const TextStyle(
      fontFamily: _font,
      color:      Color(0xFF555961),
      fontWeight: FontWeight.w400,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFF2A2D32)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFF2A2D32)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:   const BorderSide(color: Color(0xFFFFA500), width: 1.5),
    ),
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFFFA500),
      foregroundColor: Colors.white,
      elevation:       0,
      textStyle: const TextStyle(
        fontFamily:  _font,
        fontWeight:  FontWeight.w600,
        fontSize:    16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  ),

  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFE8EAED),
      side:            const BorderSide(color: Color(0xFF2A2D32)),
      textStyle: const TextStyle(
        fontFamily:  _font,
        fontWeight:  FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  ),

  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor:      Color(0xFF0F1012),
    selectedItemColor:    Color(0xFFE8EAED),
    unselectedItemColor:  Color(0xFF555961),
    selectedLabelStyle:   TextStyle(fontFamily: _font, fontWeight: FontWeight.w700),
    unselectedLabelStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w400),
  ),
);

// ═══════════════════════════════════════════════════════════════
//  SHARED TEXT THEME
// ═══════════════════════════════════════════════════════════════
TextTheme _buildTextTheme(Color base) {
  return TextTheme(
    displayLarge:   TextStyle(fontFamily: _font, fontSize: 57, fontWeight: FontWeight.w700, color: base),
    displayMedium:  TextStyle(fontFamily: _font, fontSize: 45, fontWeight: FontWeight.w600, color: base),
    displaySmall:   TextStyle(fontFamily: _font, fontSize: 36, fontWeight: FontWeight.w600, color: base),
    headlineLarge:  TextStyle(fontFamily: _font, fontSize: 32, fontWeight: FontWeight.w700, color: base),
    headlineMedium: TextStyle(fontFamily: _font, fontSize: 28, fontWeight: FontWeight.w600, color: base),
    headlineSmall:  TextStyle(fontFamily: _font, fontSize: 24, fontWeight: FontWeight.w600, color: base),
    titleLarge:     TextStyle(fontFamily: _font, fontSize: 22, fontWeight: FontWeight.w600, color: base),
    titleMedium:    TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w500, color: base),
    titleSmall:     TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w500, color: base),
    bodyLarge:      TextStyle(fontFamily: _font, fontSize: 16, fontWeight: FontWeight.w400, color: base),
    bodyMedium:     TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w400, color: base),
    bodySmall:      TextStyle(fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w400, color: base),
    labelLarge:     TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w600, color: base),
    labelMedium:    TextStyle(fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w500, color: base),
    labelSmall:     TextStyle(fontFamily: _font, fontSize: 11, fontWeight: FontWeight.w400, color: base),
  );
}


const kPrimary = Color(0xFFFF7A00);
const kPrimaryDark = Color(0xFFE06A00);
const kPrimaryLight = Color(0xFFFF9A33);
const kSuccess = Color(0xFF4CAF50);
const kError = Color(0xFFE53935);

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimary,
        brightness: Brightness.light,
        primary: kPrimary,
        onPrimary: Colors.white,
        secondary: kPrimaryLight,
        surface: Colors.white,
        onSurface: const Color(0xFF1A1A1A),
        surfaceContainerHighest: const Color(0xFFF5F5F5),
        outline: const Color(0xFFE0E0E0),
      ),
      scaffoldBackgroundColor: Colors.white,
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF1A1A1A),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Color(0xFF1A1A1A),
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 15),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFEEEEEE), width: 1),
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimary,
        brightness: Brightness.dark,
        primary: kPrimary,
        onPrimary: Colors.white,
        secondary: kPrimaryLight,
        surface: const Color(0xFF1C1C1E),
        onSurface: const Color(0xFFF2F2F7),
        surfaceContainerHighest: const Color(0xFF2C2C2E),
        outline: const Color(0xFF3A3A3C),
      ),
      scaffoldBackgroundColor: const Color(0xFF000000),
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF000000),
        foregroundColor: Color(0xFFF2F2F7),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Color(0xFFF2F2F7),
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2C2C2E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: Color(0xFF6E6E73), fontSize: 15),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1C1C1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF3A3A3C), width: 1),
        ),
      ),
    );
  }
}



const String kGoogleMapsApiKey = ApiServices.googleMapsApiKey;

// Parcel Brand Colors (InDrive-inspired green + orange accent)
const Color kParcelPrimary = Color(0xFF1DC760);      // InDrive green
const Color kParcelSecondary = Color(0xFF0A0A0A);    // Near black
const Color kParcelAccent = Color(0xFFFFB800);       // Warm yellow/amber
const Color kParcelBackground = Color(0xFFF5F5F5);
const Color kParcelSurface = Color(0xFFFFFFFF);
const Color kParcelError = Color(0xFFE53935);
const Color kParcelText1 = Color(0xFF0A0A0A);
const Color kParcelText2 = Color(0xFF6B6B6B);
const Color kParcelDivider = Color(0xFFE8E8E8);
const Color kPickupGreen = Color(0xFF1DC760);
const Color kDropRed = Color(0xFFFF4444);
const Color kDarkCard = Color(0xFF1A1A1A);
const Color kDarkBg = Color(0xFF0D0D0D);

// class AppTheme {
//   static ThemeData get lightTheme => ThemeData(
//     useMaterial3: true,
//     colorScheme: ColorScheme.fromSeed(
//       seedColor: kParcelPrimary,
//       brightness: Brightness.light,
//     ),
//     fontFamily: 'SF Pro Display',
//     scaffoldBackgroundColor: kParcelBackground,
//     appBarTheme: const AppBarTheme(
//       backgroundColor: kParcelSurface,
//       elevation: 0,
//       centerTitle: true,
//       iconTheme: IconThemeData(color: kParcelText1),
//       titleTextStyle: TextStyle(
//         color: kParcelText1,
//         fontSize: 17,
//         fontWeight: FontWeight.w700,
//       ),
//     ),
//     elevatedButtonTheme: ElevatedButtonThemeData(
//       style: ElevatedButton.styleFrom(
//         backgroundColor: kParcelPrimary,
//         foregroundColor: Colors.white,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(14),
//         ),
//         elevation: 0,
//         textStyle: const TextStyle(
//           fontSize: 16,
//           fontWeight: FontWeight.w700,
//         ),
//       ),
//     ),
//   );
// }