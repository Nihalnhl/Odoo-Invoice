import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

enum PaymentMethod {
  cash,
  bank,
  card,
  upi,
  stripe,
  paypal,
  razorpay,
}

enum PaymentStatus {
  pending,
  processing,
  completed,
  failed,
  cancelled,
  refunded,
}

class PaymentGatewayConfig {
  final String? stripePublishableKey;
  final String? stripeSecretKey;
  final String? paypalClientId;
  final String? paypalClientSecret;
  final String? razorpayKeyId;
  final String? razorpayKeySecret;
  final bool sandboxMode;

  const PaymentGatewayConfig({
    this.stripePublishableKey,
    this.stripeSecretKey,
    this.paypalClientId,
    this.paypalClientSecret,
    this.razorpayKeyId,
    this.razorpayKeySecret,
    this.sandboxMode = true,
  });
}

class PaymentResult {
  final bool success;
  final String? transactionId;
  final String? paymentMethodId;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  final String? errorMessage;
  final String? errorCode;
  final DateTime? paymentDate;
  final Map<String, dynamic>? additionalData;

  const PaymentResult({
    required this.success,
    this.transactionId,
    this.paymentMethodId,
    required this.amount,
    required this.method,
    required this.status,
    this.errorMessage,
    this.errorCode,
    this.paymentDate,
    this.additionalData,
  });

  // Getter for payment method name
  String? get paymentMethod {
    switch (method) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bank:
        return 'Bank Transfer';
      case PaymentMethod.card:
        return 'Credit/Debit Card';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.stripe:
        return 'Stripe';
      case PaymentMethod.paypal:
        return 'PayPal';
      case PaymentMethod.razorpay:
        return 'Razorpay';
    }
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'transaction_id': transactionId,
    'payment_method_id': paymentMethodId,
    'amount': amount,
    'method': method.name,
    'status': status.name,
    'error_message': errorMessage,
    'error_code': errorCode,
    'payment_date': paymentDate?.toIso8601String(),
    'additional_data': additionalData,
  };
}

class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  PaymentGatewayConfig? _config;
  final Dio _dio = Dio();

  void configure(PaymentGatewayConfig config) {
    _config = config;
  }

  // Process payment based on method
  Future<PaymentResult> processPayment({
    required double amount,
    required PaymentMethod method,
    required String currency,
    String? description,
    Map<String, dynamic>? customerData,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      switch (method) {
        case PaymentMethod.cash:
        case PaymentMethod.bank:
          return _processOfflinePayment(amount, method, currency, description);
        
        case PaymentMethod.card:
        case PaymentMethod.stripe:
          return await _processStripePayment(amount, currency, description, customerData, metadata);
        
        case PaymentMethod.paypal:
          return await _processPayPalPayment(amount, currency, description, customerData, metadata);
        
        case PaymentMethod.upi:
        case PaymentMethod.razorpay:
          return await _processRazorpayPayment(amount, currency, description, customerData, metadata);
        
        default:
          throw Exception('Unsupported payment method: $method');
      }
    } catch (e) {
      return PaymentResult(
        success: false,
        amount: amount,
        method: method,
        status: PaymentStatus.failed,
        errorMessage: e.toString(),
        errorCode: 'PROCESSING_ERROR',
        paymentDate: DateTime.now(),
      );
    }
  }

  // Process offline payments (cash, bank transfer)
  PaymentResult _processOfflinePayment(
    double amount,
    PaymentMethod method,
    String currency,
    String? description,
  ) {
    // For offline payments, we just record them as pending verification
    return PaymentResult(
      success: true,
      transactionId: 'OFFLINE_${DateTime.now().millisecondsSinceEpoch}',
      amount: amount,
      method: method,
      status: PaymentStatus.pending,
      paymentDate: DateTime.now(),
      additionalData: {
        'currency': currency,
        'description': description,
        'requires_verification': true,
      },
    );
  }

  // Process Stripe payments
  Future<PaymentResult> _processStripePayment(
    double amount,
    String currency,
    String? description,
    Map<String, dynamic>? customerData,
    Map<String, dynamic>? metadata,
  ) async {
    if (_config?.stripeSecretKey == null) {
      throw Exception('Stripe not configured');
    }

    try {
      // Create payment intent
      final response = await _dio.post(
        'https://api.stripe.com/v1/payment_intents',
        data: {
          'amount': (amount * 100).round(), // Stripe expects cents
          'currency': currency.toLowerCase(),
          'description': description,
          'metadata': metadata ?? {},
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer ${_config!.stripeSecretKey}',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );

      final paymentIntent = response.data;
      
      return PaymentResult(
        success: true,
        transactionId: paymentIntent['id'],
        paymentMethodId: paymentIntent['payment_method'],
        amount: amount,
        method: PaymentMethod.stripe,
        status: PaymentStatus.processing,
        paymentDate: DateTime.now(),
        additionalData: {
          'client_secret': paymentIntent['client_secret'],
          'currency': currency,
          'stripe_payment_intent': paymentIntent,
        },
      );
    } catch (e) {
      throw Exception('Stripe payment failed: $e');
    }
  }

  // Process PayPal payments
  Future<PaymentResult> _processPayPalPayment(
    double amount,
    String currency,
    String? description,
    Map<String, dynamic>? customerData,
    Map<String, dynamic>? metadata,
  ) async {
    if (_config?.paypalClientId == null || _config?.paypalClientSecret == null) {
      throw Exception('PayPal not configured');
    }

    try {
      // Get access token
      final tokenResponse = await _dio.post(
        _config!.sandboxMode 
          ? 'https://api.sandbox.paypal.com/v1/oauth2/token'
          : 'https://api.paypal.com/v1/oauth2/token',
        data: 'grant_type=client_credentials',
        options: Options(
          headers: {
            'Authorization': 'Basic ${base64Encode(utf8.encode('${_config!.paypalClientId}:${_config!.paypalClientSecret}'))}',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );

      final accessToken = tokenResponse.data['access_token'];

      // Create payment
      final paymentResponse = await _dio.post(
        _config!.sandboxMode
          ? 'https://api.sandbox.paypal.com/v2/checkout/orders'
          : 'https://api.paypal.com/v2/checkout/orders',
        data: {
          'intent': 'CAPTURE',
          'purchase_units': [
            {
              'amount': {
                'currency_code': currency.toUpperCase(),
                'value': amount.toStringAsFixed(2),
              },
              'description': description,
            }
          ],
          'application_context': {
            'return_url': 'https://your-app.com/payment/success',
            'cancel_url': 'https://your-app.com/payment/cancel',
          },
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        ),
      );

      final order = paymentResponse.data;
      
      return PaymentResult(
        success: true,
        transactionId: order['id'],
        amount: amount,
        method: PaymentMethod.paypal,
        status: PaymentStatus.processing,
        paymentDate: DateTime.now(),
        additionalData: {
          'currency': currency,
          'paypal_order': order,
          'approval_url': order['links']?.firstWhere(
            (link) => link['rel'] == 'approve',
            orElse: () => null,
          )?['href'],
        },
      );
    } catch (e) {
      throw Exception('PayPal payment failed: $e');
    }
  }

  // Process Razorpay payments (for UPI and Indian payments)
  Future<PaymentResult> _processRazorpayPayment(
    double amount,
    String currency,
    String? description,
    Map<String, dynamic>? customerData,
    Map<String, dynamic>? metadata,
  ) async {
    if (_config?.razorpayKeyId == null || _config?.razorpayKeySecret == null) {
      throw Exception('Razorpay not configured');
    }

    try {
      // Create order
      final response = await _dio.post(
        'https://api.razorpay.com/v1/orders',
        data: {
          'amount': (amount * 100).round(), // Razorpay expects paise
          'currency': currency.toUpperCase(),
          'notes': metadata ?? {},
        },
        options: Options(
          headers: {
            'Authorization': 'Basic ${base64Encode(utf8.encode('${_config!.razorpayKeyId}:${_config!.razorpayKeySecret}'))}',
            'Content-Type': 'application/json',
          },
        ),
      );

      final order = response.data;
      
      return PaymentResult(
        success: true,
        transactionId: order['id'],
        amount: amount,
        method: PaymentMethod.razorpay,
        status: PaymentStatus.processing,
        paymentDate: DateTime.now(),
        additionalData: {
          'currency': currency,
          'razorpay_order': order,
          'key_id': _config!.razorpayKeyId,
        },
      );
    } catch (e) {
      throw Exception('Razorpay payment failed: $e');
    }
  }

  // Verify payment status
  Future<PaymentResult> verifyPayment({
    required String transactionId,
    required PaymentMethod method,
  }) async {
    try {
      switch (method) {
        case PaymentMethod.stripe:
          return await _verifyStripePayment(transactionId);
        case PaymentMethod.paypal:
          return await _verifyPayPalPayment(transactionId);
        case PaymentMethod.razorpay:
          return await _verifyRazorpayPayment(transactionId);
        default:
          throw Exception('Payment verification not supported for $method');
      }
    } catch (e) {
      return PaymentResult(
        success: false,
        transactionId: transactionId,
        amount: 0,
        method: method,
        status: PaymentStatus.failed,
        errorMessage: e.toString(),
        errorCode: 'VERIFICATION_ERROR',
        paymentDate: DateTime.now(),
      );
    }
  }

  Future<PaymentResult> _verifyStripePayment(String paymentIntentId) async {
    final response = await _dio.get(
      'https://api.stripe.com/v1/payment_intents/$paymentIntentId',
      options: Options(
        headers: {
          'Authorization': 'Bearer ${_config!.stripeSecretKey}',
        },
      ),
    );

    final paymentIntent = response.data;
    final status = paymentIntent['status'];
    
    PaymentStatus paymentStatus;
    switch (status) {
      case 'succeeded':
        paymentStatus = PaymentStatus.completed;
        break;
      case 'processing':
        paymentStatus = PaymentStatus.processing;
        break;
      case 'canceled':
        paymentStatus = PaymentStatus.cancelled;
        break;
      default:
        paymentStatus = PaymentStatus.failed;
    }

    return PaymentResult(
      success: status == 'succeeded',
      transactionId: paymentIntentId,
      amount: (paymentIntent['amount'] as int) / 100.0,
      method: PaymentMethod.stripe,
      status: paymentStatus,
      errorMessage: status != 'succeeded' ? 'Payment failed with status: $status' : null,
      errorCode: status != 'succeeded' ? status.toUpperCase() : null,
      paymentDate: DateTime.now(),
      additionalData: {'stripe_payment_intent': paymentIntent},
    );
  }

  Future<PaymentResult> _verifyPayPalPayment(String orderId) async {
    // Get access token first
    final tokenResponse = await _dio.post(
      _config!.sandboxMode 
        ? 'https://api.sandbox.paypal.com/v1/oauth2/token'
        : 'https://api.paypal.com/v1/oauth2/token',
      data: 'grant_type=client_credentials',
      options: Options(
        headers: {
          'Authorization': 'Basic ${base64Encode(utf8.encode('${_config!.paypalClientId}:${_config!.paypalClientSecret}'))}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
    );

    final accessToken = tokenResponse.data['access_token'];

    final response = await _dio.get(
      _config!.sandboxMode
        ? 'https://api.sandbox.paypal.com/v2/checkout/orders/$orderId'
        : 'https://api.paypal.com/v2/checkout/orders/$orderId',
      options: Options(
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      ),
    );

    final order = response.data;
    final status = order['status'];
    
    PaymentStatus paymentStatus;
    switch (status) {
      case 'COMPLETED':
        paymentStatus = PaymentStatus.completed;
        break;
      case 'APPROVED':
        paymentStatus = PaymentStatus.processing;
        break;
      case 'VOIDED':
        paymentStatus = PaymentStatus.cancelled;
        break;
      default:
        paymentStatus = PaymentStatus.failed;
    }

    final amount = double.parse(order['purchase_units'][0]['amount']['value']);

    return PaymentResult(
      success: status == 'COMPLETED',
      transactionId: orderId,
      amount: amount,
      method: PaymentMethod.paypal,
      status: paymentStatus,
      errorMessage: status != 'COMPLETED' ? 'Payment failed with status: $status' : null,
      errorCode: status != 'COMPLETED' ? status : null,
      paymentDate: DateTime.now(),
      additionalData: {'paypal_order': order},
    );
  }

  Future<PaymentResult> _verifyRazorpayPayment(String orderId) async {
    final response = await _dio.get(
      'https://api.razorpay.com/v1/orders/$orderId',
      options: Options(
        headers: {
          'Authorization': 'Basic ${base64Encode(utf8.encode('${_config!.razorpayKeyId}:${_config!.razorpayKeySecret}'))}',
        },
      ),
    );

    final order = response.data;
    final status = order['status'];
    
    PaymentStatus paymentStatus;
    switch (status) {
      case 'paid':
        paymentStatus = PaymentStatus.completed;
        break;
      case 'attempted':
        paymentStatus = PaymentStatus.processing;
        break;
      default:
        paymentStatus = PaymentStatus.pending;
    }

    return PaymentResult(
      success: status == 'paid',
      transactionId: orderId,
      amount: (order['amount'] as int) / 100.0,
      method: PaymentMethod.razorpay,
      status: paymentStatus,
      errorMessage: status != 'paid' ? 'Payment failed with status: $status' : null,
      errorCode: status != 'paid' ? status : null,
      paymentDate: DateTime.now(),
      additionalData: {'razorpay_order': order},
    );
  }

  // Refund payment
  Future<PaymentResult> refundPayment({
    required String transactionId,
    required PaymentMethod method,
    required double amount,
    String? reason,
  }) async {
    try {
      switch (method) {
        case PaymentMethod.stripe:
          return await _refundStripePayment(transactionId, amount, reason);
        case PaymentMethod.paypal:
          return await _refundPayPalPayment(transactionId, amount, reason);
        case PaymentMethod.razorpay:
          return await _refundRazorpayPayment(transactionId, amount, reason);
        default:
          throw Exception('Refund not supported for $method');
      }
    } catch (e) {
      return PaymentResult(
        success: false,
        transactionId: transactionId,
        amount: amount,
        method: method,
        status: PaymentStatus.failed,
        errorMessage: e.toString(),
        errorCode: 'REFUND_ERROR',
        paymentDate: DateTime.now(),
      );
    }
  }

  Future<PaymentResult> _refundStripePayment(String paymentIntentId, double amount, String? reason) async {
    final response = await _dio.post(
      'https://api.stripe.com/v1/refunds',
      data: {
        'payment_intent': paymentIntentId,
        'amount': (amount * 100).round(),
        'reason': reason ?? 'requested_by_customer',
      },
      options: Options(
        headers: {
          'Authorization': 'Bearer ${_config!.stripeSecretKey}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
    );

    final refund = response.data;
    
    return PaymentResult(
      success: refund['status'] == 'succeeded',
      transactionId: refund['id'],
      amount: (refund['amount'] as int) / 100.0,
      method: PaymentMethod.stripe,
      status: refund['status'] == 'succeeded' ? PaymentStatus.refunded : PaymentStatus.failed,
      errorMessage: refund['status'] != 'succeeded' ? 'Refund failed' : null,
      errorCode: refund['status'] != 'succeeded' ? refund['status'].toString().toUpperCase() : null,
      paymentDate: DateTime.now(),
      additionalData: {'stripe_refund': refund},
    );
  }

  Future<PaymentResult> _refundPayPalPayment(String captureId, double amount, String? reason) async {
    // Implementation for PayPal refunds
    throw UnimplementedError('PayPal refunds not yet implemented');
  }

  Future<PaymentResult> _refundRazorpayPayment(String paymentId, double amount, String? reason) async {
    // Implementation for Razorpay refunds
    throw UnimplementedError('Razorpay refunds not yet implemented');
  }

  // Get available payment methods
  List<PaymentMethod> getAvailablePaymentMethods() {
    final methods = <PaymentMethod>[
      PaymentMethod.cash,
      PaymentMethod.bank,
    ];

    if (_config?.stripeSecretKey != null) {
      methods.addAll([PaymentMethod.card, PaymentMethod.stripe]);
    }

    if (_config?.paypalClientId != null) {
      methods.add(PaymentMethod.paypal);
    }

    if (_config?.razorpayKeyId != null) {
      methods.addAll([PaymentMethod.upi, PaymentMethod.razorpay]);
    }

    return methods;
  }

  // Get payment method display name
  String getPaymentMethodName(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bank:
        return 'Bank Transfer';
      case PaymentMethod.card:
        return 'Credit/Debit Card';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.stripe:
        return 'Stripe';
      case PaymentMethod.paypal:
        return 'PayPal';
      case PaymentMethod.razorpay:
        return 'Razorpay';
    }
  }
}
