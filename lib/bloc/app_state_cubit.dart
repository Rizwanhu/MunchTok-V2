import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/cache_service.dart';
import '../theme/app_theme.dart';
import 'app_state_state.dart';

class AppStateCubit extends Cubit<AppStateState> {
  AppStateCubit() : super(AppStateState.initial());

  Future<void> initialize() async {
    emit(state.copyWith(isBusy: true));

    final cachedThemeMode = CacheService.instance.getThemeMode(
      fallback: AppTheme.defaultMode,
    );

    emit(
      state.copyWith(
        themeMode: cachedThemeMode,
        isReady: true,
        isBusy: false,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) return;

    emit(state.copyWith(themeMode: mode));
    await CacheService.instance.saveThemeMode(mode);
  }

  Future<void> toggleThemeMode() async {
    final next = switch (state.themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await setThemeMode(next);
  }

  Future<void> resetThemeMode() async {
    await setThemeMode(AppTheme.defaultMode);
  }
}
