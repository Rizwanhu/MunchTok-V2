import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppStateState {
  const AppStateState({
    required this.themeMode,
    required this.isReady,
    required this.isBusy,
  });

  final ThemeMode themeMode;
  final bool isReady;
  final bool isBusy;

  factory AppStateState.initial() {
    return const AppStateState(
      themeMode: AppTheme.defaultMode,
      isReady: false,
      isBusy: false,
    );
  }

  AppStateState copyWith({
    ThemeMode? themeMode,
    bool? isReady,
    bool? isBusy,
  }) {
    return AppStateState(
      themeMode: themeMode ?? this.themeMode,
      isReady: isReady ?? this.isReady,
      isBusy: isBusy ?? this.isBusy,
    );
  }
}
