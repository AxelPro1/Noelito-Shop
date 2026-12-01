import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../admin/domain/store_admin_controller.dart';
import '../../checkout/domain/models/order_payment_models.dart';
import '../domain/models/apparel_models.dart';

typedef JsonMap = Map<String, dynamic>;

final class StoreSnapshot {
  final List<ApparelProduct> products;
  final List<String> categories;
  final List<String> heroImages;
  final List<QrPaymentAsset> qrAssets;

  const StoreSnapshot({
    required this.products,
    required this.categories,
    required this.heroImages,
    required this.qrAssets,
  });
}

final class OrderSubmissionException implements Exception {
  final String message;
  const OrderSubmissionException(this.message);

  @override
  String toString() => message;
}

class SupabaseStoreRepository {
  final SupabaseClient _client;

  const SupabaseStoreRepository(this._client);

  Future<StoreSnapshot> fetchStoreSnapshot() async {
    final results = await Future.wait<dynamic>([
      _client
          .from('categories')
          .select('name')
          .eq('is_active', true)
          .order('sort_order', ascending: true),
      _client
          .from('products')
          .select(
            'sku, title, tagline, description, fabric_spec, rating, '
            'reviews_count, spec_comfort, spec_materials, spec_upper, '
            'spec_outsole, original_price_bob, retail_price_bob, '
            'tier3_price_bob, tier6_price_bob, colors, available_sizes, '
            'stock_cbba, stock_scz, stock_lpz, gallery_urls, '
            'care_addon_title, care_addon_price_bob, categories(name)',
          )
          .eq('is_active', true)
          .order('created_at', ascending: false),
      _client
          .from('hero_slides')
          .select('image_url')
          .eq('is_active', true)
          .order('sort_order', ascending: true),
      _client
          .from('payment_qr_codes')
          .select(
            'id, bank_name, account_holder, image_url, is_active, created_at',
          )
          .eq('is_active', true)
          .limit(1),
    ]);

    final rawCategories = _asJsonList(results[0]);
    final rawProducts = _asJsonList(results[1]);
    final rawHero = _asJsonList(results[2]);
    final rawQrs = _asJsonList(results[3]);

    final categories = rawCategories
        .map((row) => (row['name'] as String? ?? '').trim())
        .where((name) => name.isNotEmpty)
        .toList();

    final products = rawProducts.map(_mapProductRow).toList();

    final heroImages = rawHero
        .map((row) => (row['image_url'] as String? ?? '').trim())
        .where((url) => url.isNotEmpty)
        .toList();

    final qrAssets = rawQrs.map(_mapQrRow).toList();

    return StoreSnapshot(
      products: products,
      categories: categories,
      heroImages: heroImages,
      qrAssets: qrAssets,
    );
  }

  /// Ejecuta la función PostgreSQL atómica `create_qr_order` (calcula precios y descuenta stock).
  Future<ConfirmedOrderReceipt> createQrOrder({
    required BoliviaCity selectedCity,
    required DeliveryFulfillmentMode fulfillmentMode,
    required List<CartLineItem> items,
  }) async {
    final payloadItems = items.map((item) {
      return <String, dynamic>{
        'sku': item.product.sku,
        'color_name': item.colorName,
        'quantities_by_size': item.quantitiesBySize,
        'has_care_protection': item.hasCareProtection,
      };
    }).toList();

    final String dbFulfillmentMode =
        fulfillmentMode == DeliveryFulfillmentMode.expressDelivery
        ? 'express_delivery'
        : 'store_pickup';

    try {
      final dynamic response = await _client.rpc(
        'create_qr_order',
        params: {
          'p_city_code': selectedCity.code,
          'p_fulfillment_mode': dbFulfillmentMode,
          'p_items': payloadItems,
        },
      );

      final JsonMap data = _asJsonMap(response);

      return ConfirmedOrderReceipt(
        orderCode: data['order_code'] as String? ?? 'NL-${selectedCity.code}',
        paymentReference: data['payment_reference'] as String? ?? 'QRS-BO',
        totalAmountInBob: _parseDouble(data['total_bob']),
        totalUnits: (data['total_units'] as num?)?.toInt() ?? 0,
        cityCode: selectedCity.code,
        cityFullName: selectedCity.fullName,
        fulfillmentMode: fulfillmentMode,
        confirmedAt:
            DateTime.tryParse(data['created_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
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
    } on PostgrestException catch (error) {
      throw OrderSubmissionException(error.message);
    } catch (_) {
      throw const OrderSubmissionException(
        'No se pudo registrar la orden en el servidor. Verifica tu conexión.',
      );
    }
  }

  ApparelProduct _mapProductRow(JsonMap row) {
    final categoryMap = _asJsonMap(row['categories']);
    final categoryName = (categoryMap['name'] as String?) ?? 'Tenis';

    final retailPrice = _parseDouble(row['retail_price_bob'], fallback: 350);
    final tier3Price = _parseDouble(
      row['tier3_price_bob'],
      fallback: retailPrice,
    );
    final tier6Price = _parseDouble(
      row['tier6_price_bob'],
      fallback: tier3Price,
    );

    final parsedColors = _asJsonList(row['colors'])
        .map(
          (c) => ColorVariant(
            id: (c['id'] as String?) ?? 'std',
            name: (c['name'] as String?) ?? 'Estándar',
            colorHex: _parseHexColor(c['hex'] as String?),
          ),
        )
        .toList();

    final parsedSizes = (row['available_sizes'] as List? ?? const [])
        .map((s) => s.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    final parsedGallery = (row['gallery_urls'] as List? ?? const [])
        .map((u) => u.toString().trim())
        .where((u) => u.isNotEmpty)
        .toList();

    return ApparelProduct(
      sku: (row['sku'] as String?) ?? 'NL-SKU',
      title: (row['title'] as String?) ?? 'Producto Noelito',
      tagline: (row['tagline'] as String?) ?? 'EDICIÓN LIMITADA • NOELITO SHOP',
      description: (row['description'] as String?) ?? '',
      category: categoryName,
      fabricSpec: (row['fabric_spec'] as String?) ?? '',
      rating: _parseDouble(row['rating'], fallback: 4.9),
      reviewsCount: (row['reviews_count'] as num?)?.toInt() ?? 0,
      specComfort: (row['spec_comfort'] as String?) ?? 'PRO-CUSHION',
      specMaterials: (row['spec_materials'] as String?) ?? 'PREMIUM',
      specUpper: (row['spec_upper'] as String?) ?? 'REFORZADO',
      specOutsole: (row['spec_outsole'] as String?) ?? 'ALTA TRACCIÓN',
      originalPriceInBob: _parseDouble(
        row['original_price_bob'],
        fallback: retailPrice * 1.2,
      ),
      priceTiers: [
        PriceTier(
          minQuantity: 1,
          unitPriceInBob: retailPrice,
          label: '1 - 2 uds',
        ),
        PriceTier(
          minQuantity: 3,
          unitPriceInBob: tier3Price,
          label: '3 - 5 uds',
        ),
        PriceTier(
          minQuantity: 6,
          unitPriceInBob: tier6Price,
          label: '6+ Mayorista',
        ),
      ],
      colors: parsedColors.isNotEmpty
          ? parsedColors
          : const [
              ColorVariant(
                id: 'obs',
                name: 'Obsidiana',
                colorHex: Color(0xFF18181B),
              ),
            ],
      availableSizes: parsedSizes.isNotEmpty ? parsedSizes : const ['M', 'L'],
      storeStockByCity: {
        BoliviaCity.cbba: (row['stock_cbba'] as num?)?.toInt() ?? 0,
        BoliviaCity.scz: (row['stock_scz'] as num?)?.toInt() ?? 0,
        BoliviaCity.lpz: (row['stock_lpz'] as num?)?.toInt() ?? 0,
      },
      previewIcon: categoryName.toLowerCase().contains('tenis')
          ? Icons.roller_skating_rounded
          : Icons.checkroom_rounded,
      galleryUrls: parsedGallery,
      careAddOnTitle:
          (row['care_addon_title'] as String?) ??
          'Escudo Protector + Empaque Premium',
      careAddOnPriceInBob: _parseDouble(
        row['care_addon_price_bob'],
        fallback: 30,
      ),
    );
  }

  QrPaymentAsset _mapQrRow(JsonMap row) {
    return QrPaymentAsset(
      id: (row['id'] as String?) ?? 'qr_remote',
      bankName: (row['bank_name'] as String?) ?? 'QR Simple Bolivia',
      accountHolder: (row['account_holder'] as String?) ?? 'Noelito Shop',
      imageSource: (row['image_url'] as String?) ?? '',
      isActive: (row['is_active'] as bool?) ?? true,
      uploadedAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  List<JsonMap> _asJsonList(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  JsonMap _asJsonMap(Object? raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  double _parseDouble(Object? value, {double fallback = 0.0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  Color _parseHexColor(String? rawHex) {
    if (rawHex == null || rawHex.trim().isEmpty) return const Color(0xFF18181B);
    final cleaned = rawHex.replaceFirst('#', '').trim();
    final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final parsed = int.tryParse(fullHex, radix: 16);
    return parsed != null ? Color(parsed) : const Color(0xFF18181B);
  }
}
