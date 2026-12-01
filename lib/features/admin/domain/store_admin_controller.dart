import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../catalog/data/catalog_seed_data.dart';
import '../../catalog/data/supabase_store_repository.dart';
import '../../catalog/domain/models/apparel_models.dart';
import '../../checkout/domain/models/order_payment_models.dart';

final class QrPaymentAsset {
  final String id;
  final String bankName;
  final String accountHolder;
  final String imageSource;
  final bool isActive;
  final DateTime uploadedAt;

  const QrPaymentAsset({
    required this.id,
    required this.bankName,
    required this.accountHolder,
    required this.imageSource,
    required this.isActive,
    required this.uploadedAt,
  });
}

class StoreAdminController extends ChangeNotifier {
  final List<ApparelProduct> _products = List<ApparelProduct>.from(
    kCatalogProducts,
  );
  final List<String> _categories = ['Tenis', 'Streetwear', 'Deportiva'];
  final List<String> _heroImages = List<String>.from(
    kCatalogProducts.first.galleryUrls,
  );
  final List<QrPaymentAsset> _qrAssets = [];

  SupabaseStoreRepository? _repository;
  RealtimeChannel? _realtimeChannel;
  Timer? _realtimeDebounce;
  Timer? _reconnectTimer;

  bool _isDisposed = false;
  bool _isSyncing = false;
  bool _isConnectedToSupabase = false;
  bool _isRealtimeSubscribed = false;
  String? _lastSyncError;

  List<ApparelProduct> get products => List.unmodifiable(_products);
  List<String> get categories => List.unmodifiable(_categories);
  List<String> get heroImages => List.unmodifiable(_heroImages);
  List<QrPaymentAsset> get qrAssets => List.unmodifiable(_qrAssets);
  bool get isSyncing => _isSyncing;
  bool get isConnectedToSupabase => _isConnectedToSupabase;
  bool get isRealtimeSubscribed => _isRealtimeSubscribed;
  String? get lastSyncError => _lastSyncError;

  QrPaymentAsset? get activeQrAsset {
    for (final qr in _qrAssets) {
      if (qr.isActive) return qr;
    }
    return _qrAssets.isNotEmpty ? _qrAssets.first : null;
  }

  Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      debugPrint(
        '[NOELITO REALTIME] SupabaseConfig no configurado. Usando datos locales.',
      );
      return;
    }

    final client = Supabase.instance.client;
    _repository = SupabaseStoreRepository(client);
    await refreshFromSupabase();
    _subscribeToRealtime(client);
  }

  Future<void> refreshFromSupabase() async {
    final repo = _repository;
    if (repo == null || _isDisposed) return;

    _isSyncing = true;
    _lastSyncError = null;
    _safeNotify();

    try {
      final snapshot = await repo.fetchStoreSnapshot();

      if (snapshot.products.isNotEmpty) {
        _products
          ..clear()
          ..addAll(snapshot.products);
      }
      if (snapshot.categories.isNotEmpty) {
        _categories
          ..clear()
          ..addAll(snapshot.categories);
      }
      if (snapshot.heroImages.isNotEmpty) {
        _heroImages
          ..clear()
          ..addAll(snapshot.heroImages);
      }
      _qrAssets
        ..clear()
        ..addAll(snapshot.qrAssets);

      _isConnectedToSupabase = true;
      debugPrint(
        '[NOELITO REALTIME] Catálogo sincronizado: ${_products.length} productos, ${_heroImages.length} banners, ${_qrAssets.length} QR activo.',
      );
    } catch (error) {
      _lastSyncError =
          'Sin conexión con el servidor. Mostrando catálogo local.';
      debugPrint('[NOELITO REALTIME] Error al sincronizar: $error');
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Crea la orden en Supabase (RPC atómica) y recarga el stock actualizado.
  Future<ConfirmedOrderReceipt> submitQrOrder({
    required BoliviaCity selectedCity,
    required DeliveryFulfillmentMode fulfillmentMode,
    required List<CartLineItem> items,
  }) async {
    final repo = _repository;
    if (repo != null && SupabaseConfig.isConfigured) {
      final receipt = await repo.createQrOrder(
        selectedCity: selectedCity,
        fulfillmentMode: fulfillmentMode,
        items: items,
      );
      unawaited(refreshFromSupabase());
      return receipt;
    }

    await Future<void>.delayed(const Duration(milliseconds: 900));
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 9000) + 1000;
    final totalUnits = items.fold(0, (sum, item) => sum + item.totalUnits);
    final totalBob = items.fold(0.0, (sum, item) => sum + item.subtotalInBob);

    return ConfirmedOrderReceipt(
      orderCode: 'NL-${selectedCity.code}-$suffix',
      paymentReference: 'QRS-BO-${now.millisecondsSinceEpoch % 100000}',
      totalAmountInBob: totalBob,
      totalUnits: totalUnits,
      cityCode: selectedCity.code,
      cityFullName: selectedCity.fullName,
      fulfillmentMode: fulfillmentMode,
      confirmedAt: now,
      lines: items
          .map(
            (item) => OrderLineSummary(
              sku: item.product.sku,
              title: item.product.title,
              colorName: item.colorName,
              totalUnits: item.totalUnits,
              subtotalInBob: item.subtotalInBob,
            ),
          )
          .toList(),
    );
  }

  void _subscribeToRealtime(SupabaseClient client) {
    if (_isDisposed) return;

    _reconnectTimer?.cancel();
    if (_realtimeChannel != null) {
      unawaited(client.removeChannel(_realtimeChannel!));
      _realtimeChannel = null;
    }

    void scheduleRefresh(PostgresChangePayload payload) {
      debugPrint(
        '[NOELITO REALTIME] Cambio detectado en ${payload.table} (${payload.eventType.name})',
      );
      _realtimeDebounce?.cancel();
      _realtimeDebounce = Timer(const Duration(milliseconds: 250), () {
        unawaited(refreshFromSupabase());
      });
    }

    _realtimeChannel = client
        .channel(
          'noelito-store-realtime-${DateTime.now().millisecondsSinceEpoch}',
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: scheduleRefresh,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'categories',
          callback: scheduleRefresh,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'hero_slides',
          callback: scheduleRefresh,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'payment_qr_codes',
          callback: scheduleRefresh,
        )
        .subscribe((status, error) {
          debugPrint(
            '[NOELITO REALTIME] Estado del canal: $status | error: $error',
          );

          if (status == RealtimeSubscribeStatus.subscribed) {
            _isRealtimeSubscribed = true;
            _safeNotify();
            return;
          }

          if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut ||
              status == RealtimeSubscribeStatus.closed) {
            _isRealtimeSubscribed = false;
            _safeNotify();
            _scheduleReconnect(client);
          }
        });
  }

  void _scheduleReconnect(SupabaseClient client) {
    if (_isDisposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () {
      if (_isDisposed) return;
      debugPrint('[NOELITO REALTIME] Reintentando conexión WebSocket...');
      _subscribeToRealtime(client);
    });
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _realtimeDebounce?.cancel();
    _reconnectTimer?.cancel();
    if (_realtimeChannel != null && SupabaseConfig.isConfigured) {
      unawaited(Supabase.instance.client.removeChannel(_realtimeChannel!));
      _realtimeChannel = null;
    }
    super.dispose();
  }
}
