// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../domain/models/apparel_models.dart';

class CategoriesScreen extends StatefulWidget {
  final List<ApparelProduct> products;
  final List<String> categories;
  final BoliviaCity selectedCity;
  final ValueChanged<String> onSelectCategoryToExplore;
  final ValueChanged<ApparelProduct> onOpenProduct;

  const CategoriesScreen({
    super.key,
    required this.products,
    required this.categories,
    required this.selectedCity,
    required this.onSelectCategoryToExplore,
    required this.onOpenProduct,
  });

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final ScrollController _scrollController = ScrollController();
  String _activeFilter = 'Todo';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> filters = ['Todo', ...widget.categories];
    if (!filters.contains(_activeFilter)) {
      _activeFilter = 'Todo';
    }

    final visibleProducts = _activeFilter == 'Todo'
        ? widget.products
        : widget.products
              .where(
                (p) => p.category.toLowerCase() == _activeFilter.toLowerCase(),
              )
              .toList();

    return KineticGridBackdrop(
      scrollController: _scrollController,
      accentGlow: AppTokens.voltAccent,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 14,
                18,
                10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ARCHIVE // ${widget.selectedCity.fullName.toUpperCase()}',
                        style: AppTokens.monoTelemetry(
                          fontSize: 10.5,
                          color: AppTokens.voltAccent,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.elevatedSurface,
                          borderRadius: AppTokens.radiusPill,
                          border: Border.all(color: AppTokens.borderSubtle),
                        ),
                        child: Text(
                          '${visibleProducts.length} DROPS',
                          style: AppTokens.monoTelemetry(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'COLECCIÓN NOELITO',
                    style: AppTokens.editorialSerif(fontSize: 30),
                  ),
                ],
              ),
            ),
          ),

          // Filtros dinámicos sincronizados con el Panel Administrador
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = filters[index];
                    final isSelected = filter == _activeFilter;
                    return GsapPressable(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _activeFilter = filter);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: AppTokens.gsapPower3Out,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTokens.voltAccent
                              : AppTokens.cardSurface,
                          borderRadius: AppTokens.radiusPill,
                          border: Border.all(
                            color: isSelected
                                ? AppTokens.voltAccent
                                : AppTokens.borderSubtle,
                          ),
                        ),
                        child: Text(
                          filter.toUpperCase(),
                          style: AppTokens.monoTelemetry(
                            fontSize: 11,
                            color: isSelected
                                ? AppTokens.textDark
                                : AppTokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          if (visibleProducts.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 100),
                  child: GlassSurface(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          color: AppTokens.voltAccent,
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'SIN PRODUCTOS EN "$_activeFilter"',
                          textAlign: TextAlign.center,
                          style: AppTokens.editorialSerif(fontSize: 18),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Agrega productos a esta categoría desde el Panel Administrador.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTokens.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 124),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.63,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final product = visibleProducts[index];
                  return ScrollReveal3DCard(
                    scrollController: _scrollController,
                    child: GsapPressable(
                      onTap: () => widget.onOpenProduct(product),
                      child: GlassSurface(
                        borderRadius: BorderRadius.circular(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Hero(
                                    tag: 'cat_${product.sku}',
                                    child: NoelitoFastImage(
                                      galleryUrls: product.galleryUrls,
                                      autoPlayInterval: const Duration(
                                        milliseconds: 2000,
                                      ),
                                      fallbackIcon: product.previewIcon,
                                      targetCacheWidthPx: 480,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(19),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.72,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        product.sku,
                                        style: AppTokens.monoTelemetry(
                                          fontSize: 8.5,
                                          color: AppTokens.voltAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 8,
                                    bottom: 8,
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: const BoxDecoration(
                                        color: AppTokens.voltAccent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        color: AppTokens.textDark,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTokens.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    product.fabricSpec,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTokens.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Bs. ${product.basePriceInBob.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: AppTokens.voltAccent,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '6+: ${product.wholesalePriceInBob.toStringAsFixed(0)}',
                                        style: AppTokens.monoTelemetry(
                                          fontSize: 9.5,
                                          color: AppTokens.savingsEmerald,
                                          letterSpacing: 0.4,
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
                  );
                }, childCount: visibleProducts.length),
              ),
            ),
        ],
      ),
    );
  }
}
