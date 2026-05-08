import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/cache_service.dart';
import 'app_state_state.dart';

class AppStateCubit extends Cubit<AppStateState> {
  AppStateCubit() : super(AppStateState.initial());

  Future<void> initialize() async {
    emit(state.copyWith(isBusy: true));

    final cachedThemeMode = CacheService.instance.getThemeMode(
      fallback: ThemeMode.light,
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
    final nextMode =
        state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(nextMode);
  }

  Future<void> resetThemeMode() async {
    await setThemeMode(ThemeMode.light);
  }
}
