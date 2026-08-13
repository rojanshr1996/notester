import 'package:flutter/material.dart';
import 'package:notester/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppColors {
  AppColors._();

  static const Color cDeepBlue = Color(0xff223E6D);
  static const Color cBlue = Color(0xff007aff);
  static Color cBlueShadow = const Color(0xff007aff).withValues(alpha: 0.15);
  static const Color cBlueAccent = Color(0xff40c4ff);
  static const Color cSkyBlue = Color(0xff348CC3);
  static const Color cFadedBlue = Color(0xff92A5C6);
  static const Color cRed = Color(0xfff44336);
  static const Color cFadedRed = Color.fromARGB(255, 221, 72, 62);
  static const Color cRedAccent = Color(0xffbe4d25);
  static const Color cBlueLight = Color(0xff92A5C6);
  static const Color cGreen = Color(0xff78c478);
  static const Color cGreenAccent = Color(0xff94d354);
  static const Color cYellow = Color(0xFFF5E612);
  static const Color cDeepYellow = Color(0xFFFFD000);
  static const Color cWhite = Color(0xffFFFFFF);
  static const Color cLight = Color(0xfffafafa);
  static const Color cBlack = Color(0xff202020);
  static Color cBlackShadow = const Color(0xff202020).withValues(alpha: 0.1);
  static const Color cGrey = Color(0xffa8a8a8);
  static const Color cDeepGrey = Color(0xff858585);
  static const Color transparent = Colors.transparent;

  static const Color cDarkBlue = Color(0xff0b2d39);
  static const Color cDarkBlueAccent = Color(0xFF164F64);
  static const Color cDarkBlueLight = Color(0xFFBBE4F3);
  static const Color cLightShade = Color(0xffe9f5f9);
  static const Color cBlueShade = Color(0xFF2282A5);
  static const Color cDarkTextShade = Color(0xff041014);
}

class ThemeClass {
  static ThemeData lightTheme = ThemeData(
      scaffoldBackgroundColor: AppColors.cLightShade,
      primaryColor: AppColors.cLight,
      fontFamily: "euclid",
      splashColor: AppColors.cBlueShade.withAlpha(40),
      highlightColor: AppColors.transparent,
      hintColor: AppColors.cGrey,
      colorScheme: ColorScheme.light(
        surface: AppColors.cLight,
        onSurface: AppColors.cDarkBlue,
        error: AppColors.cRedAccent,
        onError: AppColors.cLight,
        primary: AppColors.cDarkBlueAccent,
        onPrimary: AppColors.cLight,
        secondary: AppColors.cDarkBlue,
        onSecondary: AppColors.cLight,
        shadow: AppColors.cBlackShadow.withValues(alpha: 0.2),
        outline: AppColors.cDarkBlueAccent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.cLight,
        surfaceTintColor: Colors.transparent,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.cDarkBlueAccent,
      ),
      buttonTheme: const ButtonThemeData(
        highlightColor: AppColors.transparent,
        buttonColor: AppColors.cDarkBlueAccent,
        colorScheme: ColorScheme.light(
          surface: AppColors.cLight,
          onSurface: AppColors.cDarkBlue,
          error: AppColors.cRedAccent,
          primary: AppColors.cDarkBlueAccent,
          onPrimary: AppColors.cLight,
          secondary: AppColors.cLight,
          onSecondary: AppColors.cDarkBlue,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.cDarkBlueAccent,
          foregroundColor: AppColors.cLight,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.cDarkBlueAccent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.cDarkBlueAccent,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.cDarkBlueAccent,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
            fontSize: 28,
            fontWeight: black,
            color: AppColors.cBlack,
            letterSpacing: 0.5),
        titleMedium: TextStyle(
            fontSize: 24, fontWeight: black, color: AppColors.cDarkBlueAccent),
        titleSmall: TextStyle(
            fontSize: 20, fontWeight: black, color: AppColors.cDarkBlueAccent),
        headlineLarge: TextStyle(
            fontSize: 28, fontWeight: bold, color: AppColors.cDarkBlue),
        headlineMedium: TextStyle(
            fontSize: 24, fontWeight: bold, color: AppColors.cDarkBlue),
        headlineSmall: TextStyle(
            fontSize: 20, fontWeight: bold, color: AppColors.cDarkBlue),
        bodyLarge: TextStyle(
            fontSize: 16, fontWeight: semibold, color: AppColors.cBlack),
        bodyMedium: TextStyle(fontSize: 14, color: AppColors.cBlack),
        bodySmall: TextStyle(fontSize: 12, color: AppColors.cBlack),
        displayLarge:
            TextStyle(fontSize: 24, color: AppColors.cBlack, fontWeight: bold),
        displayMedium:
            TextStyle(fontSize: 20, color: AppColors.cBlack, fontWeight: bold),
        displaySmall: TextStyle(
            fontSize: 18, color: AppColors.cBlack, fontWeight: semibold),
        labelSmall: TextStyle(fontSize: 12, color: AppColors.cBlack),
        labelMedium: TextStyle(color: AppColors.cDarkBlue),
        labelLarge: TextStyle(
            fontSize: 16, color: AppColors.cBlack, fontWeight: semibold),
      ),
      appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.transparent,
          iconTheme: IconThemeData(color: AppColors.cDarkBlueAccent),
          titleTextStyle: TextStyle(
              fontSize: 20,
              color: AppColors.cDarkBlue,
              fontWeight: bold,
              fontFamily: "euclid")),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.cLight,
        textStyle: TextStyle(color: AppColors.cBlack, fontFamily: "euclid"),
        surfaceTintColor: Colors.transparent,
      ),
      dropdownMenuTheme: const DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(AppColors.cLight),
        ),
        textStyle: TextStyle(color: AppColors.cBlack, fontFamily: "euclid"),
      ),
      tabBarTheme:
          const TabBarThemeData(indicatorColor: AppColors.cDeepYellow));

  static ThemeData darkTheme = ThemeData(
    scaffoldBackgroundColor: AppColors.cDarkBlueAccent,
    primaryColor: AppColors.cDarkBlue,
    fontFamily: "euclid",
    splashColor: AppColors.cBlueShade.withAlpha(40),
    highlightColor: AppColors.transparent,
    hintColor: AppColors.cFadedBlue,
    colorScheme: ColorScheme.dark(
      error: AppColors.cRedAccent,
      onError: AppColors.cLight,
      primary: AppColors.cDarkBlueLight,
      onPrimary: AppColors.cDarkBlue,
      secondary: AppColors.cYellow,
      onSecondary: AppColors.cDarkBlue,
      shadow: AppColors.cBlackShadow.withAlpha(150),
      surface: AppColors.cDarkBlue,
      onSurface: AppColors.cLight,
      outline: AppColors.cLight,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.cDarkBlue,
      surfaceTintColor: Colors.transparent,
    ),
    iconTheme: const IconThemeData(
      color: AppColors.cLight,
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
          fontSize: 28,
          fontWeight: black,
          color: AppColors.cLight,
          letterSpacing: 0.5),
      titleMedium:
          TextStyle(fontSize: 24, fontWeight: bold, color: AppColors.cLight),
      titleSmall:
          TextStyle(fontSize: 20, fontWeight: bold, color: AppColors.cLight),
      headlineLarge:
          TextStyle(fontSize: 28, fontWeight: bold, color: AppColors.cLight),
      headlineMedium:
          TextStyle(fontSize: 24, fontWeight: bold, color: AppColors.cLight),
      headlineSmall:
          TextStyle(fontSize: 20, fontWeight: bold, color: AppColors.cLight),
      bodyLarge: TextStyle(
          fontSize: 16, fontWeight: semibold, color: AppColors.cLight),
      bodyMedium: TextStyle(fontSize: 14, color: AppColors.cLight),
      bodySmall: TextStyle(fontSize: 12, color: AppColors.cLight),
      displayLarge:
          TextStyle(fontSize: 24, color: AppColors.cLight, fontWeight: bold),
      displayMedium:
          TextStyle(fontSize: 20, color: AppColors.cLight, fontWeight: bold),
      displaySmall: TextStyle(
          fontSize: 18, color: AppColors.cLight, fontWeight: semibold),
      labelSmall: TextStyle(fontSize: 12, color: AppColors.cLight),
      labelMedium: TextStyle(color: AppColors.cLight),
      labelLarge: TextStyle(
          fontSize: 16, color: AppColors.cLight, fontWeight: semibold),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.cLight,
    ),
    buttonTheme: const ButtonThemeData(
      buttonColor: AppColors.cDarkBlueAccent,
      highlightColor: AppColors.transparent,
      splashColor: AppColors.cDarkBlue,
      colorScheme: ColorScheme.dark(
        error: AppColors.cRedAccent,
        onError: AppColors.cLight,
        primary: AppColors.cDarkBlueAccent,
        onPrimary: AppColors.cLight,
        secondary: AppColors.cLight,
        onSecondary: AppColors.cDarkBlue,
        surface: AppColors.cDarkBlue,
        onSurface: AppColors.cLight,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cDarkBlueAccent,
        foregroundColor: AppColors.cLight,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.cLight,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.cLight,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.transparent,
      iconTheme: IconThemeData(color: AppColors.cLight),
      titleTextStyle: TextStyle(
          fontSize: 20,
          color: AppColors.cLight,
          fontWeight: bold,
          fontFamily: "euclid"),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.cDarkBlue,
      textStyle: TextStyle(color: AppColors.cLight, fontFamily: "euclid"),
      surfaceTintColor: Colors.transparent,
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.cDarkBlue),
      ),
      textStyle: TextStyle(color: AppColors.cLight, fontFamily: "euclid"),
    ),
    tabBarTheme: const TabBarThemeData(indicatorColor: AppColors.cYellow),
  );
}

class DarkThemePreference {
  static const themStatus = "THEMESTATUS";

  setDarkTheme(bool value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(themStatus, value);
  }

  Future<bool> getTheme() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(themStatus) ?? false;
  }
}
