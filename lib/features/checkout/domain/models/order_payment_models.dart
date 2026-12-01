enum DeliveryFulfillmentMode {
  expressDelivery('Envío Express 24h', 'Entrega a domicilio asegurada'),
  storePickup('Recojo en Tienda', 'Listo hoy sin costo adicional');

  final String title;
  final String subtitle;
  const DeliveryFulfillmentMode(this.title, this.subtitle);
}

final class OrderLineSummary {
  final String sku;
  final String title;
  final String colorName;
  final int totalUnits;
  final double subtotalInBob;

  const OrderLineSummary({
    required this.sku,
    required this.title,
    required this.colorName,
    required this.totalUnits,
    required this.subtotalInBob,
  });
}

final class ConfirmedOrderReceipt {
  final String orderCode;
  final String paymentReference;
  final double totalAmountInBob;
  final int totalUnits;
  final String cityCode;
  final String cityFullName;
  final DeliveryFulfillmentMode fulfillmentMode;
  final DateTime confirmedAt;
  final List<OrderLineSummary> lines;

  const ConfirmedOrderReceipt({
    required this.orderCode,
    required this.paymentReference,
    required this.totalAmountInBob,
    required this.totalUnits,
    required this.cityCode,
    required this.cityFullName,
    required this.fulfillmentMode,
    required this.confirmedAt,
    required this.lines,
  });
}

/// Estados explícitos del ciclo de vida de un pago QR Simple
sealed class QrPaymentViewState {
  const QrPaymentViewState();
}

final class QrPaymentAwaitingTransfer extends QrPaymentViewState {
  final int remainingSeconds;
  const QrPaymentAwaitingTransfer({required this.remainingSeconds});
}

final class QrPaymentVerifying extends QrPaymentViewState {
  const QrPaymentVerifying();
}

final class QrPaymentConfirmed extends QrPaymentViewState {
  final ConfirmedOrderReceipt receipt;
  const QrPaymentConfirmed({required this.receipt});
}

final class QrPaymentExpired extends QrPaymentViewState {
  const QrPaymentExpired();
}
