import 'package:app/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'firebase_options.dart';

// Screens are routed by AppRoot
import 'bloc/app_state_cubit.dart';
import 'bloc/app_state_state.dart';
import 'bloc/cart_cubit.dart';
import 'models/dish.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/customer/customer_search_results_screen.dart';
import 'screens/customer/dish_detail_screen.dart';
import 'services/cache_service.dart';
import 'theme/app_theme.dart';
import 'services/messaging_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('Background push received: ${message.messageId}');
}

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

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 4. Initialize Supabase
  // Uses .env values if available, otherwise falls back to your provided strings
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'REMOVED',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'REMOVED',
  );

  // 5. Initialize Stripe (Only on Mobile, as flutter_stripe doesn't support Web out of the box without extra setup)
  if (!kIsWeb) {
    try {
      Stripe.publishableKey =
          dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? 'pk_test_your_key_here';
      await Stripe.instance.applySettings();
    } catch (e, st) {
      debugPrint('Stripe init failed (payments disabled until fixed): $e\n$st');
    }
  }

  // 6. Initialize Messaging (Push Notifications)
  await MessagingService.instance.initialize();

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
      title: '',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(), // Teammate's work kept
      themeMode: themeMode,
      home: const SplashScreen(),
      routes: {
        '/customer/search': (_) => const CustomerSearchResultsScreen(),
        '/customer/cart': (_) => const CartScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/customer/dish-detail') {
          final dish = Dish.tryFromNavArgs(settings.arguments);
          if (dish == null) {
            return MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Center(child: Text('Missing dish'))),
            );
          }
          return MaterialPageRoute<void>(builder: (_) => DishDetailScreen(dish: dish));
        }
        return null;
      },
    );
  }
}