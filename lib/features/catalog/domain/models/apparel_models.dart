// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

enum BoliviaCity {
  cbba('CBBA', 'Cochabamba'),
  scz('SCZ', 'Santa Cruz'),
  lpz('LPZ', 'La Paz');

  final String code;
  final String fullName;
  const BoliviaCity(this.code, this.fullName);
}

final class PriceTier {
  final int minQuantity;
  final double unitPriceInBob;
  final String label;

  const PriceTier({
    required this.minQuantity,
    required this.unitPriceInBob,
    required this.label,
  });
}

final class ColorVariant {
  final String id;
  final String name;
  final Color colorHex;

  const ColorVariant({
    required this.id,
    required this.name,
    required this.colorHex,
  });
}

final class ApparelProduct {
  final String sku;
  final String title;
  final String tagline;
  final String description;
  final String category;
  final String fabricSpec;
  final double rating;
  final int reviewsCount;
  final String specComfort;
  final String specMaterials;
  final String specUpper;
  final String specOutsole;
  final double originalPriceInBob;
  final List<PriceTier> priceTiers;
  final List<ColorVariant> colors;
  final List<String> availableSizes;
  final Map<BoliviaCity, int> storeStockByCity;
  final IconData previewIcon;
  final List<String> galleryUrls;
  final String careAddOnTitle;
  final double careAddOnPriceInBob;

  const ApparelProduct({
    required this.sku,
    required this.title,
    this.tagline = 'DISEÑO ICÓNICO & AMORTIGUACIÓN PREMIUM',
    this.description = 'Una fusión de herencia clásica y tecnología moderna, con malla transpirable, gamuza premium y suela de alta tracción para confort todo el día.',
    required this.category,
    required this.fabricSpec,
    this.rating = 4.9,
    this.reviewsCount = 320,
    this.specComfort = 'PRO-CUSHION',
    this.specMaterials = 'RIPSTOP & GAMUZA',
    this.specUpper = 'CUERO GRANO ENTERO',
    this.specOutsole = 'CAUCHO FLEXIBLE',
    required this.originalPriceInBob,
    required this.priceTiers,
    required this.colors,
    required this.availableSizes,
    required this.storeStockByCity,
    required this.previewIcon,
    required this.galleryUrls,
    required this.careAddOnTitle,
    required this.careAddOnPriceInBob,
  });

  String? get imageUrl => galleryUrls.isNotEmpty ? galleryUrls.first : null;
  double get basePriceInBob => priceTiers.first.unitPriceInBob;
  double get wholesalePriceInBob => priceTiers.last.unitPriceInBob;
  double get directSavingsInBob => originalPriceInBob - basePriceInBob;
  double get monthlyInstallmentInBob => (basePriceInBob * 1.12) / 12;

  double calculateUnitPriceForQuantity(int totalUnits) {
    double activePrice = basePriceInBob;
    for (final tier in priceTiers) {
      if (totalUnits >= tier.minQuantity) {
        activePrice = tier.unitPriceInBob;
      }
    }
    return activePrice;
  }
}

final class CartLineItem {
  final ApparelProduct product;
  final String colorName;
  final Map<String, int> quantitiesBySize;
  final bool hasCareProtection;

  const CartLineItem({
    required this.product,
    required this.colorName,
    required this.quantitiesBySize,
    this.hasCareProtection = false,
  });

  int get totalUnits =>
      quantitiesBySize.values.fold(0, (sum, qty) => sum + qty);

  double get activeUnitPriceInBob =>
      product.calculateUnitPriceForQuantity(totalUnits);

  double get subtotalInBob {
    final protectionCost = hasCareProtection
        ? product.careAddOnPriceInBob
        : 0.0;
    return (activeUnitPriceInBob * totalUnits) + protectionCost;
  }

  CartLineItem copyWith({
    Map<String, int>? quantitiesBySize,
    bool? hasCareProtection,
  }) {
    return CartLineItem(
      product: product,
      colorName: colorName,
      quantitiesBySize: quantitiesBySize ?? this.quantitiesBySize,
      hasCareProtection: hasCareProtection ?? this.hasCareProtection,
    );
  }
}
