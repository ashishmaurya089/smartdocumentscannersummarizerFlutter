import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../constants/app_constants.dart';

class PaymentService {
  late Razorpay _razorpay;

  PaymentService() {
    _razorpay = Razorpay();
  }

  void initialize({
    required Function(PaymentSuccessResponse) onSuccess,
    required Function(PaymentFailureResponse) onFailure,
    required Function(ExternalWalletResponse) onExternalWallet,
  }) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onFailure);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, onExternalWallet);
  }

  Future<void> initiatePremiumPayment({
    required String orderId,
    required String userId,
    required String userName,
    required String userEmail,
    required String userContact,
    required double amount,
  }) async {
    final options = {
      'key': AppConstants.razorpayKeyId,
      'amount': (amount * 100).toInt(), // Convert to paise
      'name': 'Expense Tracker & Scanner',
      'description': 'Premium Subscription',
      'prefill': {
        'contact': userContact,
        'email': userEmail,
        'name': userName,
      },
      'external': {
        'wallets': ['paytm'],
      },
      'order_id': orderId,
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      throw Exception('Payment initiation failed: $e');
    }
  }

  void dispose() {
    _razorpay.clear();
  }
}

