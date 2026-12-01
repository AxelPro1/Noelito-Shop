// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../data/catalog_seed_data.dart';
import '../../domain/models/apparel_models.dart';

class GsapPinnedGarmentHeroDelegate extends SliverPersistentHeaderDelegate {
  final ApparelProduct featuredProduct;
  final BoliviaCity selectedCity;
  final VoidCallback onTapInspect;

  const GsapPinnedGarmentHeroDelegate({
    required this.featuredProduct,
    required this.selectedCity,
    required this.onTapInspect,
  });

  @override
  double get minExtent => 120.0;

  @override
  double get maxExtent => 340.0;

  List<String> get _heroRotatingGallery {
    final urls = <String>[
      ...featuredProduct.galleryUrls,
      for (final item in kCatalogProducts) ...item.galleryUrls,
    ];
    return urls.toSet().toList();
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final int cityStock = featuredProduct.storeStockByCity[selectedCity] ?? 0;

    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTapInspect,
        child: Container(
          color: AppTokens.obsidianCanvas,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Carrusel de Fondo en Pantalla Completa que rota cada 1.5 segundos (1500ms)
              NoelitoFastImage(
                galleryUrls: _heroRotatingGallery,
                autoPlayInterval: const Duration(milliseconds: 1500),
                fallbackIcon: featuredProduct.previewIcon,
                targetCacheWidthPx: 800,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.zero,
              ),

              // 2. Gradiente Minimalista Oscuro para legibilidad perfecta del texto
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.45),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Indicadores Minimalistas Superiores
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GlassSurface(
                      borderRadius: AppTokens.radiusPill,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        'STOCK ${selectedCity.code}: $cityStock UDS',
                        style: const TextStyle(
                          color: AppTokens.textPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    GlassSurface(
                      borderRadius: AppTokens.radiusPill,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      glowColor: AppTokens.alibabaAccent,
                      child: const Text(
                        'MAYORISTA 6+',
                        style: TextStyle(
                          color: AppTokens.alibabaAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 4. Tarjeta Editorial Inferior
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: GlassSurface(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              featuredProduct.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTokens.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${featuredProduct.fabricSpec} • Toca para ver colección',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTokens.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: const BoxDecoration(
                          color: AppTokens.textPrimary,
                          borderRadius: AppTokens.radiusInner,
                        ),
                        child: Text(
                          'Bs. ${featuredProduct.basePriceInBob.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant GsapPinnedGarmentHeroDelegate oldDelegate) {
    return oldDelegate.featuredProduct != featuredProduct ||
        oldDelegate.selectedCity != selectedCity;
  }
}
