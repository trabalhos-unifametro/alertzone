import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static const SystemUiOverlayStyle lightOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0xFF4268B3),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF4268B3),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: true,
  );

  static const SystemUiOverlayStyle darkOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0xFF1A2742),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF12161F),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: true,
  );

  static const SystemUiOverlayStyle systemOverlayStyle = lightOverlayStyle;

  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    return brightness == Brightness.dark ? darkOverlayStyle : lightOverlayStyle;
  }

  static final ColorScheme lightColorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary500,
    brightness: Brightness.light,
  );

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: lightColorScheme,
    textTheme: GoogleFonts.poppinsTextTheme(),
    scaffoldBackgroundColor: AppColors.primary50,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary500,
      foregroundColor: Colors.white,
      elevation: 0,
      systemOverlayStyle: lightOverlayStyle,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary500,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );

  static final ColorScheme darkColorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary500,
    brightness: Brightness.dark,
    surface: const Color(0xFF181E2B),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: darkColorScheme,
    textTheme: GoogleFonts.poppinsTextTheme(
      ThemeData.dark().textTheme,
    ),
    scaffoldBackgroundColor: const Color(0xFF12161F),
    canvasColor: const Color(0xFF181E2B),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Color(0xFF181E2B),
      surfaceTintColor: Color(0xFF181E2B),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1A2742),
      foregroundColor: Colors.white,
      elevation: 0,
      systemOverlayStyle: darkOverlayStyle,
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF1D2536),
      surfaceTintColor: const Color(0xFF1D2536),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF181E2B),
      surfaceTintColor: Color(0xFF181E2B),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF1D2536),
      surfaceTintColor: Color(0xFF1D2536),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary500,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );
}
