import 'api_service.dart';

class PaymentInit {
  final String? payUrl;
  final String? paymentRef;
  final bool alreadyPaid;
  const PaymentInit({this.payUrl, this.paymentRef, this.alreadyPaid = false});
}

class PaymentState {
  final String paymentStatus; // unpaid | pending | paid
  final String? status; // statut de la commande
  const PaymentState(this.paymentStatus, this.status);
  bool get isPaid => paymentStatus == 'paid';
}

class PaymentService {
  /// POST /api/payments/init {orderId}
  /// - mode DHMAD : {payUrl, paymentRef, paymentStatus: 'pending'}
  /// - mode simulation : {paymentStatus: 'paid'} (aucun lien à ouvrir)
  static Future<PaymentInit> init(String orderId) async {
    final r = await ApiService.post('/payments/init', {'orderId': orderId});
    final Map m = r is Map ? r : {};
    final url = m['payUrl']?.toString();
    return PaymentInit(
      payUrl: (url == null || url.isEmpty) ? null : url,
      paymentRef: m['paymentRef']?.toString(),
      alreadyPaid: m['paymentStatus']?.toString() == 'paid',
    );
  }

  /// GET /api/payments/:orderId/status (le backend se synchronise lui-même avec DHMAD)
  static Future<PaymentState> status(String orderId) async {
    final r = await ApiService.get('/payments/$orderId/status');
    final Map m = r is Map ? r : {};
    return PaymentState(
      (m['paymentStatus'] ?? 'unpaid').toString(),
      m['status']?.toString(),
    );
  }
}