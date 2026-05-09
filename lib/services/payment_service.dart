import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;

/// Stripe Payment Sheet for checkout (mobile).
///
/// **Security:** This uses [STRIPE_SECRET_KEY] from `.env` to create PaymentIntents
/// from the app. That is acceptable for local/hackathon demos only. In production,
/// create PaymentIntents on your server or a Supabase Edge Function and return only
/// the `client_secret` to the client.
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  static const _zeroDecimalCurrencies = {
    'bif',
    'clp',
    'djf',
    'gnf',
    'jpy',
    'kmf',
    'krw',
    'mga',
    'pyg',
    'rwf',
    'ugx',
    'vnd',
    'vuv',
    'xaf',
    'xof',
    'xpf',
  };

  /// [amountMajor] is in main units (e.g. PKR rupees as shown in the cart).
  Future<bool> initPaymentSheet({
    required num amountMajor,
    String merchantDisplayName = 'MunchTok',
  }) async {
    if (kIsWeb) {
      debugPrint('Stripe Payment Sheet is not used on web in this build.');
      return true;
    }

    final secretKey = dotenv.env['STRIPE_SECRET_KEY']?.trim() ?? '';
    if (secretKey.isEmpty) {
      debugPrint('STRIPE_SECRET_KEY is missing in .env');
      return false;
    }

    final currency = (dotenv.env['STRIPE_CURRENCY'] ?? 'pkr').toLowerCase().trim();
    final amountMinor = _majorToStripeMinorUnits(amountMajor, currency);

    try {
      final response = await http
          .post(
            Uri.parse('https://api.stripe.com/v1/payment_intents'),
            headers: {
              'Authorization': 'Bearer $secretKey',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
              'amount': amountMinor.toString(),
              'currency': currency,
              'automatic_payment_methods[enabled]': 'true',
            },
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('Stripe PaymentIntent failed (${response.statusCode}): ${response.body}');
        return false;
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) return false;
      final clientSecret = data['client_secret'] as String?;
      if (clientSecret == null || clientSecret.isEmpty) return false;

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: merchantDisplayName,
          style: ThemeMode.system,
        ),
      );
      return true;
    } catch (e, st) {
      debugPrint('initPaymentSheet error: $e\n$st');
      return false;
    }
  }

  Future<bool> presentPaymentSheet() async {
    if (kIsWeb) return true;

    try {
      await Stripe.instance.presentPaymentSheet();
      return true;
    } on StripeException catch (e) {
      debugPrint('Stripe: ${e.error.code} ${e.error.localizedMessage}');
      return false;
    } catch (e, st) {
      debugPrint('presentPaymentSheet error: $e\n$st');
      return false;
    }
  }

  static int _majorToStripeMinorUnits(num amountMajor, String currency) {
    if (_zeroDecimalCurrencies.contains(currency)) {
      return amountMajor.round();
    }
    return (amountMajor * 100).round();
  }
}
