import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/app_state_cubit.dart';
import '../bloc/app_state_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppStateCubit, AppStateState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Home')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.isReady
                      ? 'Theme: ${state.themeMode.name}'
                      : 'Loading state...',
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: state.isBusy
                      ? null
                      : context.read<AppStateCubit>().toggleThemeMode,
                  child: const Text('Toggle Theme'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
