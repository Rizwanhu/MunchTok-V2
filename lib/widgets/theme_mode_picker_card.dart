import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/app_state_cubit.dart';
import '../bloc/app_state_state.dart';

class ThemeModePickerCard extends StatelessWidget {
  const ThemeModePickerCard({super.key});

  static String _label(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'Default (System)',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
  }

  static IconData _icon(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.settings_suggest,
      ThemeMode.light => Icons.light_mode,
      ThemeMode.dark => Icons.dark_mode,
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppStateCubit, AppStateState>(
      builder: (context, state) {
        final selected = state.themeMode;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ...ThemeMode.values.map(
                  (mode) => RadioListTile<ThemeMode>(
                    value: mode,
                    groupValue: selected,
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(_icon(mode)),
                    title: Text(_label(mode)),
                    onChanged: state.isBusy
                        ? null
                        : (m) {
                            if (m == null) return;
                            context.read<AppStateCubit>().setThemeMode(m);
                          },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

