import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/utils/app_colors.dart';
import 'theme_state.dart';

/// Cubit responsible for managing application theme state (Light/Dark mode).
class ThemeCubit extends Cubit<ThemeState> {
  final DarkThemePreference darkThemePreference;

  /// Creates a [ThemeCubit] instance and loads persisted theme preferences.
  ThemeCubit({required this.darkThemePreference})
      : super(const ThemeState(isDarkTheme: false)) {
    _loadTheme();
  }

  void _loadTheme() async {
    bool isDark = await darkThemePreference.getTheme();
    emit(ThemeState(isDarkTheme: isDark));
  }

  void toggleTheme(bool isDark) {
    darkThemePreference.setDarkTheme(isDark);
    emit(ThemeState(isDarkTheme: isDark));
  }
}
