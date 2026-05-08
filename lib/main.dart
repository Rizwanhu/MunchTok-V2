import 'package:finalpro/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';

// Screens are routed by AppRoot
import 'bloc/app_state_cubit.dart';
import 'bloc/app_state_state.dart';
import 'bloc/cart_cubit.dart';
import 'services/cache_service.dart';
import 'theme/app_theme.dart';
import 'services/messaging_service.dart';
import 'app_root.dart';

Future<void> main() async {

    // 1. Ensure Flutter is ready
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Load Environment Variables
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Warning: .env file not found. Ensure you have created it.");
  }

  // 3. Initialize Firebase 
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 4. Initialize Supabase
  // Uses .env values if available, otherwise falls back to your provided strings
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'REMOVED',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'REMOVED',
  );

  // 5. Initialize Messaging (Push Notifications)
  final messagingService = MessagingService();
  await messagingService.initialize();

  await CacheService.instance.init();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final cubit = AppStateCubit();
            Future.microtask(cubit.initialize);
            return cubit;
          },
        ),
        BlocProvider(create: (_) => CartCubit()),
      ],
      child: BlocBuilder<AppStateCubit, AppStateState>(
        builder: (context, state) => MyApp(themeMode: state.themeMode),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DishTok',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(), // Teammate's work kept
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}