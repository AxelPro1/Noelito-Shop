// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../domain/models/apparel_models.dart';
import '../widgets/alibaba_variant_matrix_sheet.dart';

class ProductDetailScreen extends StatefulWidget {
  final ApparelProduct product;
  final String? heroTag;
  final BoliviaCity selectedCity;
  final ValueChanged<CartLineItem> onAddToCart;
  final VoidCallback onGoToCart;
  final int cartBadgeCount;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.heroTag,
    required this.selectedCity,
    required this.onAddToCart,
    required this.onGoToCart,
    required this.cartBadgeCount,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  int _quickQuantity = 1;
  bool _isWishlisted = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openAlibabaVariantMatrixSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AlibabaVariantMatrixSheet(
        product: widget.product,
        initialQuantity: _quickQuantity,
        onConfirmSelection: (cartItem) {
          Navigator.pop(context);
          widget.onAddToCart(cartItem);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final int cbbaStock = p.storeStockByCity[BoliviaCity.cbba] ?? 0;
    final double unitPrice = p.calculateUnitPriceForQuantity(_quickQuantity);
    final double totalQuickPrice = unitPrice * _quickQuantity;
    final double tierProgress = (_quickQuantity / 6.0).clamp(0.16, 1.0);
    final String activeTierMessage = _quickQuantity >= 6
        ? 'TARIFA MAYORISTA MÁXIMA DESBLOQUEADA (-25%)'
        : _quickQuantity >= 3
        ? 'TARIFA INTERMEDIA ACTIVA • FALTAN ${6 - _quickQuantity} PARA MAYORISTA 6+'
        : 'AGREGA ${3 - _quickQuantity} MÁS PARA BAJAR EL PRECIO UNITARIO';

    return Scaffold(
      backgroundColor: AppTokens.obsidianCanvas,
      body: KineticGridBackdrop(
        scrollController: _scrollController,
        accentGlow: AppTokens.voltAccent,
        child: Stack(
          children: [
            CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. VITRINA 3D INTERACTIVA (ARRASTRA EL DEDO PARA INCLINAR EN 3D)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      MediaQuery.paddingOf(context).top + 62,
                      16,
                      14,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 310,
                          child: InteractiveTiltStage(
                            borderRadius: BorderRadius.circular(28),
                            child: GlassSurface(
                              borderRadius: BorderRadius.circular(28),
                              glowColor: AppTokens.voltAccent,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Hero(
                                    tag: widget.heroTag ?? 'detail_${p.sku}',
                                    child: NoelitoFastImage(
                                      galleryUrls: p.galleryUrls,
                                      autoPlayInterval: const Duration(
                                        milliseconds: 1700,
                                      ),
                                      showIndicators: true,
                                      showSideArrows: true,
                                      fallbackIcon: p.previewIcon,
                                      iconSize: 96,
                                      targetCacheWidthPx: 1200,
                                      borderRadius: BorderRadius.zero,
                                    ),
                                  ),
                                  Positioned(
                                    top: 14,
                                    left: 14,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.72,
                                        ),
                                        borderRadius: AppTokens.radiusPill,
                                        border: Border.all(
                                          color: AppTokens.borderBright,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.threed_rotation_rounded,
                                            size: 13,
                                            color: AppTokens.voltAccent,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'EFECTO 3D',
                                            style: AppTokens.monoTelemetry(
                                              fontSize: 9,
                                              color: Colors.white,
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
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. BLOQUE EDITORIAL + PRECIO ANIMADO + MEDIDOR MAYORISTA EN VIVO
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${p.category.toUpperCase()} // ${p.sku}',
                              style: AppTokens.monoTelemetry(
                                fontSize: 10.5,
                                color: AppTokens.voltAccent,
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: AppTokens.warningGold,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${p.rating} (${p.reviewsCount}+)',
                                  style: const TextStyle(
                                    color: AppTokens.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                p.title,
                                style: AppTokens.editorialSerif(fontSize: 28),
                              ),
                            ),
                            const SizedBox(width: 10),
                            EditorialCircleButton(
                              icon: _isWishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              backgroundColor: _isWishlisted
                                  ? AppTokens.primaryCrimson
                                  : AppTokens.elevatedSurface,
                              iconColor: Colors.white,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                setState(() => _isWishlisted = !_isWishlisted);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Precio animado reactivo a la cantidad
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                'Bs. ${unitPrice.toStringAsFixed(0)}',
                                key: ValueKey<double>(unitPrice),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: AppTokens.voltAccent,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Bs. ${p.originalPriceInBob.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: AppTokens.textMuted,
                                fontSize: 15,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.savingsEmerald.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: AppTokens.radiusPill,
                              ),
                              child: Text(
                                'ENVÍOS A TODA BOLIVIA',
                                style: AppTokens.monoTelemetry(
                                  fontSize: 9,
                                  color: AppTokens.savingsEmerald,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Indicador de Sucursal Única Cochabamba + Cobertura Nacional
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppTokens.cardSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTokens.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.storefront_rounded,
                                size: 15,
                                color: AppTokens.voltAccent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sucursal Cochabamba ($cbbaStock uds disponibles) • Envíos a los 9 departamentos',
                                  style: const TextStyle(
                                    color: AppTokens.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // MEDIDOR MAYORISTA INTERACTIVO (SE LLENA AL SUBIR CANTIDAD)
                        GlassSurface(
                          padding: const EdgeInsets.all(16),
                          glowColor: _quickQuantity >= 3
                              ? AppTokens.voltAccent
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeTierMessage,
                                style: AppTokens.monoTelemetry(
                                  fontSize: 9.5,
                                  color: _quickQuantity >= 3
                                      ? AppTokens.voltAccent
                                      : AppTokens.alibabaAccent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: AppTokens.radiusPill,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(end: tierProgress),
                                  duration: const Duration(milliseconds: 300),
                                  curve: AppTokens.gsapPower3Out,
                                  builder: (context, val, _) {
                                    return LinearProgressIndicator(
                                      value: val,
                                      minHeight: 7,
                                      backgroundColor:
                                          AppTokens.elevatedSurface,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            AppTokens.voltAccent,
                                          ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: p.priceTiers.map((tier) {
                                  final isReached =
                                      _quickQuantity >= tier.minQuantity;
                                  return Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Bs. ${tier.unitPriceInBob.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            color: isReached
                                                ? AppTokens.voltAccent
                                                : AppTokens.textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          tier.label,
                                          style: const TextStyle(
                                            color: AppTokens.textMuted,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          p.description,
                          style: const TextStyle(
                            color: AppTokens.textMuted,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Cuadrícula Técnica 2x2 con despliegue 3D al scroll
                        ScrollReveal3DCard(
                          scrollController: _scrollController,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _TechSpecBox(
                                      icon: Icons.air_rounded,
                                      title: 'Confort',
                                      value: p.specComfort,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _TechSpecBox(
                                      icon: Icons.grid_on_rounded,
                                      title: 'Materiales',
                                      value: p.specMaterials,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TechSpecBox(
                                      icon: Icons.shield_outlined,
                                      title: 'Corte Superior',
                                      value: p.specUpper,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _TechSpecBox(
                                      icon: Icons.layers_outlined,
                                      title: 'Suela / Base',
                                      value: p.specOutsole,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Barra Superior Flotante (Sin AppBar nativo)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 10,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  EditorialCircleButton(
                    icon: Icons.chevron_left_rounded,
                    iconSize: 24,
                    backgroundColor: AppTokens.cardSurface.withValues(
                      alpha: 0.90,
                    ),
                    iconColor: Colors.white,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.cardSurface.withValues(alpha: 0.88),
                      borderRadius: AppTokens.radiusPill,
                      border: Border.all(color: AppTokens.borderSubtle),
                    ),
                    child: Text(
                      'FICHA TÉCNICA // ${p.sku}',
                      style: AppTokens.monoTelemetry(
                        fontSize: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  EditorialCircleButton(
                    icon: Icons.shopping_bag_outlined,
                    iconSize: 18,
                    backgroundColor: AppTokens.cardSurface.withValues(
                      alpha: 0.90,
                    ),
                    iconColor: Colors.white,
                    showNotificationDot: widget.cartBadgeCount > 0,
                    onTap: widget.onGoToCart,
                  ),
                ],
              ),
            ),

            // Dock Flotante de Compra Inferior
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 12,
              child: GlassSurface(
                borderRadius: AppTokens.radiusPill,
                tintColor: const Color(0xF512141C),
                glowColor: AppTokens.voltAccent,
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AppTokens.elevatedSurface,
                        borderRadius: AppTokens.radiusPill,
                      ),
                      child: Row(
                        children: [
                          GsapPressable(
                            onTap: () {
                              if (_quickQuantity > 1) {
                                setState(() => _quickQuantity--);
                              }
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.remove,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 24,
                            child: Text(
                              '$_quickQuantity',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTokens.voltAccent,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          GsapPressable(
                            onTap: () => setState(() => _quickQuantity++),
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.add,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GsapPressable(
                        onTap: _openAlibabaVariantMatrixSheet,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppTokens.voltAccent,
                            borderRadius: AppTokens.radiusPill,
                          ),
                          child: Text(
                            'ELEGIR TALLAS  •  Bs. ${totalQuickPrice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: AppTokens.textDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 0.4,
                            ),
                          ),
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
    );
  }
}

class _TechSpecBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _TechSpecBox({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTokens.voltAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTokens.voltAccent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTokens.monoTelemetry(
                    fontSize: 9,
                    color: AppTokens.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
