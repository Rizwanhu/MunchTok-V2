// import 'dart:convert';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_stripe/flutter_stripe.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter_dotenv/flutter_dotenv.dart';
//
// class PaymentService {
//   PaymentService._();
//   static final PaymentService instance = PaymentService._();
//
//   /// Initialize the Stripe Payment Sheet
//   Future<bool> initPaymentSheet(num amount) async {
//     if (kIsWeb) {
//       debugPrint('Stripe is not supported on Flutter Web in this setup. Bypassing payment for web testing.');
//       return true; // Bypass on web
//     }
//
//     try {
//       // HACKATHON SHORTCUT:
//       // Instead of deploying a Supabase Edge Function (which requires CLI & Docker),
//       // we make a direct HTTP call to Stripe from the app.
//       // NOTE: In a real production app, NEVER put your Secret Key in the app!
//
//       final secretKey = dotenv.env['STRIPE_SECRET_KEY'];
//       if (secretKey == null || secretKey.isEmpty) {
//         debugPrint('Error: STRIPE_SECRET_KEY is missing in .env');
//         return false;
//       }
//
//       final amountInCents = (amount * 100).toInt().toString();
//
//       final response = await http.post(
//         Uri.parse('https://api.stripe.com/v1/payment_intents'),
//         headers: {
//           'Authorization': 'Bearer $secretKey',
//           'Content-Type': 'application/x-www-form-urlencoded',
//         },
//         body: {
//           'amount': amountInCents,
//           'currency': 'pkr', // Change to 'usd' if your Stripe account doesn't support PKR
//         },
//       );
//
//       if (response.statusCode != 200) {
//         debugPrint('Error creating PaymentIntent: ${response.body}');
//         return false;
//       }
//
//       final data = jsonDecode(response.body);
//       final clientSecret = data['client_secret'];
//
//       // 2. Initialize the Payment Sheet
//       await Stripe.instance.initPaymentSheet(
//         paymentSheetParameters: SetupPaymentSheetParameters(
//           paymentIntentClientSecret: clientSecret,
//           merchantDisplayName: 'Code Rush Food',
//           style: ThemeMode.system,
//         ),
//       );
//
//       return true;
//     } catch (e) {
//       debugPrint('Error initializing payment sheet: $e');
//       return false;
//     }
//   }
//
//   /// Present the Payment Sheet to the user
//   Future<bool> presentPaymentSheet() async {
//     if (kIsWeb) {
//       debugPrint('Stripe is not supported on Flutter Web. Bypassing payment for web testing.');
//       return true; // Bypass on web
//     }
//
//     try {
//       await Stripe.instance.presentPaymentSheet();
//       return true; // Payment succeeded
//     } on StripeException catch (e) {
//       debugPrint('Stripe Error: ${e.error.localizedMessage}');
//       return false; // Payment failed or canceled
//     } catch (e) {
//       debugPrint('Error presenting payment sheet: $e');
//       return false;
//     }
//   }
// }
