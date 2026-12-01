// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../../account/presentation/screens/account_screen.dart';
import '../../../admin/domain/store_admin_controller.dart';
import '../../../cart/presentation/screens/cart_screen.dart';
import '../../../checkout/domain/models/order_payment_models.dart';
import '../../domain/models/apparel_models.dart';
import 'categories_screen.dart';
import 'product_detail_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const BoliviaCity _storeBranchCity = BoliviaCity.cbba;

  final StoreAdminController _storeController = StoreAdminController();
  int _currentTabIndex = 0;

  final ScrollController _homeScrollController = ScrollController();
  late final PageController _deckController;
  Timer? _deckAutoTimer;
  double _deckPage = 0.0;
  int _activeDeckIndex = 0;
  bool _isUserDraggingDeck = false;

  final List<ConfirmedOrderReceipt> _confirmedOrders = [];

  late final List<CartLineItem> _cartItems = [
    CartLineItem(
      product: _storeController.products.first,
      colorName: 'Crema Obsidiana',
      quantitiesBySize: const {'41': 2, '42': 1},
      hasCareProtection: true,
    ),
  ];

  int get _totalCartUnits =>
      _cartItems.fold(0, (sum, item) => sum + item.totalUnits);

  @override
  void initState() {
    super.initState();
    _deckController = PageController(viewportFraction: 0.78)
      ..addListener(_onDeckScroll);
    _startDeckAutoPlay();
    unawaited(_storeController.initialize());
  }

  void _onDeckScroll() {
    if (!_deckController.hasClients) return;
    final products = _storeController.products;
    if (products.isEmpty) return;
    final double page = _deckController.page ?? 0.0;
    final int rounded = page.round().clamp(0, products.length - 1);
    setState(() {
      _deckPage = page;
      _activeDeckIndex = rounded;
    });
  }

  void _startDeckAutoPlay() {
    _deckAutoTimer?.cancel();
    _deckAutoTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (!mounted || _isUserDraggingDeck || _currentTabIndex != 0) return;
      if (!_deckController.hasClients) return;
      final products = _storeController.products;
      if (products.length <= 1) return;
      final int next = (_activeDeckIndex + 1) % products.length;
      _deckController.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: AppTokens.gsapPower3Out,
      );
    });
  }

  @override
  void dispose() {
    _deckAutoTimer?.cancel();
    _deckController.removeListener(_onDeckScroll);
    _deckController.dispose();
    _homeScrollController.dispose();
    _storeController.dispose();
    super.dispose();
  }

  void _addVariantMatrixToCart(CartLineItem newItem) {
    HapticFeedback.mediumImpact();
    setState(() => _cartItems.add(newItem));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTokens.voltAccent,
        behavior: SnackBarBehavior.floating,
        content: Text(
          '⚡ ${newItem.totalUnits} uds agregadas • Bs. ${newItem.subtotalInBob.toStringAsFixed(0)}',
          style: const TextStyle(
            color: AppTokens.textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Future<ConfirmedOrderReceipt> _submitQrOrderToSupabase(
    DeliveryFulfillmentMode fulfillmentMode,
  ) {
    return _storeController.submitQrOrder(
      selectedCity: _storeBranchCity,
      fulfillmentMode: fulfillmentMode,
      items: List<CartLineItem>.unmodifiable(_cartItems),
    );
  }

  void _handleOrderConfirmed(ConfirmedOrderReceipt receipt) {
    setState(() {
      _confirmedOrders.insert(0, receipt);
      _cartItems.clear();
    });
  }

  void _openProductDetail(
    ApparelProduct product, {
    String heroPrefix = 'deck',
  }) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      KineticHeroPageRoute<void>(
        builder: (_) => ProductDetailScreen(
          product: product,
          heroTag: '${heroPrefix}_${product.sku}',
          selectedCity: _storeBranchCity,
          onAddToCart: _addVariantMatrixToCart,
          onGoToCart: () {
            Navigator.of(context).pop();
            setState(() => _currentTabIndex = 2);
          },
          cartBadgeCount: _totalCartUnits,
        ),
      ),
    );
  }

  void _showNationalShippingInfo() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppTokens.cardSurface,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Sucursal única en Cochabamba • Envíos a los 9 departamentos de Bolivia. Elige tu destino en Tu Bolsa.',
          style: TextStyle(
            color: AppTokens.voltAccent,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTabBody() {
    final products = _storeController.products;

    switch (_currentTabIndex) {
      case 1:
        return CategoriesScreen(
          products: products,
          categories: _storeController.categories,
          selectedCity: _storeBranchCity,
          onSelectCategoryToExplore: (_) {
            setState(() => _currentTabIndex = 0);
          },
          onOpenProduct: (p) => _openProductDetail(p, heroPrefix: 'cat'),
        );
      case 2:
        return CartScreen(
          items: _cartItems,
          selectedCity: _storeBranchCity,
          activeQrAsset: _storeController.activeQrAsset,
          onToggleCareProtection: (index, value) {
            HapticFeedback.lightImpact();
            setState(() {
              _cartItems[index] = _cartItems[index].copyWith(
                hasCareProtection: value,
              );
            });
          },
          onRemoveItem: (index) {
            HapticFeedback.lightImpact();
            setState(() => _cartItems.removeAt(index));
          },
          onSubmitQrOrder: _submitQrOrderToSupabase,
          onOrderConfirmed: _handleOrderConfirmed,
          onReturnToStore: () => setState(() => _currentTabIndex = 0),
        );
      case 3:
        return AccountScreen(
          selectedCity: _storeBranchCity,
          onCityChanged: (_) {},
        );
      case 0:
      default:
        return _buildKineticFlagshipHome(products);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _storeController,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTokens.obsidianCanvas,
          extendBody: true,
          body: _buildActiveTabBody(),
          bottomNavigationBar: _KineticFloatingDock(
            selectedIndex: _currentTabIndex,
            cartBadgeCount: _totalCartUnits,
            onTabSelected: (idx) {
              HapticFeedback.selectionClick();
              setState(() => _currentTabIndex = idx);
            },
          ),
        );
      },
    );
  }

  Widget _buildKineticFlagshipHome(List<ApparelProduct> products) {
    final latestOrder = _confirmedOrders.isNotEmpty
        ? _confirmedOrders.first
        : null;
    final int safeDeckIndex = products.isEmpty
        ? 0
        : _activeDeckIndex.clamp(0, products.length - 1);
    final ApparelProduct activeProduct = products[safeDeckIndex];

    return KineticGridBackdrop(
      scrollController: _homeScrollController,
      accentGlow: safeDeckIndex.isEven
          ? AppTokens.voltAccent
          : AppTokens.alibabaAccent,
      child: RefreshIndicator(
        color: AppTokens.textDark,
        backgroundColor: AppTokens.voltAccent,
        onRefresh: _storeController.refreshFromSupabase,
        child: CustomScrollView(
          controller: _homeScrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _KineticSliverHeroDelegate(
                topPadding: MediaQuery.paddingOf(context).top,
                featuredProduct: products.first,
                heroGalleryUrls: _storeController.heroImages,
                cartBadgeCount: _totalCartUnits,
                isLiveCloud: _storeController.isConnectedToSupabase,
                onBranchBadgeTap: _showNationalShippingInfo,
                onOpenCollection: () => setState(() => _currentTabIndex = 1),
                onOpenCart: () => setState(() => _currentTabIndex = 2),
                onInspectHero: () =>
                    _openProductDetail(products.first, heroPrefix: 'hero'),
              ),
            ),

            const SliverToBoxAdapter(
              child: KineticMarqueeTicker(
                items: [
                  '⚡ DROP 04 EN VIVO',
                  'SUCURSAL COCHABAMBA',
                  'ENVÍOS A TODA BOLIVIA (9 DEPTOS)',
                  'MAYORISTA DESDE 3 UDS (-25%)',
                  'PAGO QR SIMPLE INTERBANCARIO',
                  'STOCK VERIFICADO',
                ],
              ),
            ),

            if (latestOrder != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: GlassSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    glowColor: AppTokens.savingsEmerald,
                    child: Row(
                      children: [
                        const KineticPulseDot(
                          color: AppTokens.savingsEmerald,
                          size: 7,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ORDEN ${latestOrder.orderCode} REGISTRADA',
                                style: AppTokens.monoTelemetry(
                                  fontSize: 10,
                                  color: AppTokens.savingsEmerald,
                                ),
                              ),
                              Text(
                                '${latestOrder.fulfillmentMode.title} • Despacho desde Cochabamba',
                                style: const TextStyle(
                                  color: AppTokens.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Bs. ${latestOrder.totalAmountInBob.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppTokens.voltAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ARCHIVE 0${safeDeckIndex + 1} / 0${products.length}',
                                style: AppTokens.monoTelemetry(
                                  fontSize: 10,
                                  color: AppTokens.voltAccent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'DROPS DESTACADOS',
                                style: AppTokens.editorialSerif(fontSize: 23),
                              ),
                            ],
                          ),
                          GsapPressable(
                            onTap: () => setState(() => _currentTabIndex = 1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.elevatedSurface,
                                borderRadius: AppTokens.radiusPill,
                                border: Border.all(
                                  color: AppTokens.borderSubtle,
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Text(
                                    'Ver todo',
                                    style: TextStyle(
                                      color: AppTokens.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.north_east_rounded,
                                    size: 13,
                                    color: AppTokens.voltAccent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 312,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollStartNotification) {
                            _isUserDraggingDeck = true;
                          } else if (notification is ScrollEndNotification) {
                            _isUserDraggingDeck = false;
                          }
                          return false;
                        },
                        child: PageView.builder(
                          controller: _deckController,
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final product = products[index];
                            final double delta = index - _deckPage;
                            final double clampedDelta = delta.clamp(-1.0, 1.0);
                            final double focus = (1.0 - clampedDelta.abs());
                            final double scale = 0.88 + (0.12 * focus);
                            final double rotateY = clampedDelta * -0.32;
                            final int stock =
                                product.storeStockByCity[_storeBranchCity] ?? 0;

                            final Matrix4 cardMatrix = Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(rotateY)
                              ..scale(scale, scale, 1.0);

                            return Transform(
                              alignment: Alignment.center,
                              transform: cardMatrix,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                child: GsapPressable(
                                  onTap: () => _openProductDetail(
                                    product,
                                    heroPrefix: 'deck',
                                  ),
                                  child: GlassSurface(
                                    borderRadius: BorderRadius.circular(26),
                                    glowColor: focus > 0.75
                                        ? AppTokens.voltAccent
                                        : null,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Hero(
                                          tag: 'deck_${product.sku}',
                                          child: Transform.scale(
                                            scale: 1.12,
                                            child: Transform.translate(
                                              offset: Offset(
                                                clampedDelta * 36.0,
                                                0,
                                              ),
                                              child: NoelitoFastImage(
                                                galleryUrls:
                                                    product.galleryUrls,
                                                autoPlayInterval: focus > 0.75
                                                    ? const Duration(
                                                        milliseconds: 1800,
                                                      )
                                                    : null,
                                                fallbackIcon:
                                                    product.previewIcon,
                                                targetCacheWidthPx: 800,
                                                borderRadius: BorderRadius.zero,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned.fill(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                stops: const [0.0, 0.45, 1.0],
                                                colors: [
                                                  Colors.black.withValues(
                                                    alpha: 0.35,
                                                  ),
                                                  Colors.transparent,
                                                  const Color(0xEE08090C),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 14,
                                          left: 14,
                                          right: 14,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.72),
                                                  borderRadius:
                                                      AppTokens.radiusPill,
                                                  border: Border.all(
                                                    color:
                                                        AppTokens.borderBright,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const KineticPulseDot(
                                                      color:
                                                          AppTokens.voltAccent,
                                                      size: 6,
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      '$stock UDS CBBA',
                                                      style:
                                                          AppTokens.monoTelemetry(
                                                            fontSize: 9.5,
                                                            color: Colors.white,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppTokens.voltAccent,
                                                  borderRadius:
                                                      AppTokens.radiusPill,
                                                ),
                                                child: Text(
                                                  product.sku,
                                                  style:
                                                      AppTokens.monoTelemetry(
                                                        fontSize: 9.5,
                                                        color:
                                                            AppTokens.textDark,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned(
                                          left: 16,
                                          right: 16,
                                          bottom: 16,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                product.category.toUpperCase(),
                                                style: AppTokens.monoTelemetry(
                                                  fontSize: 10,
                                                  color: AppTokens.voltAccent,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                product.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTokens.editorialSerif(
                                                  fontSize: 21,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Bs. ${product.basePriceInBob.toStringAsFixed(0)}',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 20,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          fontFeatures: [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                      Text(
                                                        '6+ Mayorista: Bs. ${product.wholesalePriceInBob.toStringAsFixed(0)}',
                                                        style: const TextStyle(
                                                          color: AppTokens
                                                              .savingsEmerald,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Container(
                                                    width: 42,
                                                    height: 42,
                                                    decoration:
                                                        const BoxDecoration(
                                                          color: AppTokens
                                                              .voltAccent,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                    child: const Icon(
                                                      Icons
                                                          .arrow_forward_rounded,
                                                      color: AppTokens.textDark,
                                                      size: 20,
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
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: AppTokens.radiusPill,
                              child: LinearProgressIndicator(
                                value: (safeDeckIndex + 1) / products.length,
                                minHeight: 3,
                                backgroundColor: AppTokens.elevatedSurface,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppTokens.voltAccent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            activeProduct.fabricSpec.split('|').first.trim(),
                            style: AppTokens.monoTelemetry(
                              fontSize: 9.5,
                              color: AppTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: ScrollReveal3DCard(
                  scrollController: _homeScrollController,
                  child: Column(
                    children: [
                      GsapPressable(
                        onTap: () => setState(() => _currentTabIndex = 1),
                        child: GlassSurface(
                          padding: const EdgeInsets.all(18),
                          glowColor: AppTokens.alibabaAccent,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTokens.alibabaAccent
                                            .withValues(alpha: 0.20),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'CURVA MAYORISTA // 3+ & 6+ UDS',
                                        style: AppTokens.monoTelemetry(
                                          fontSize: 9.5,
                                          color: AppTokens.alibabaAccent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'COMBINA TALLAS Y AHORRA HASTA 25%',
                                      style: AppTokens.editorialSerif(
                                        fontSize: 17.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Despacho desde Cochabamba a los 9 departamentos con pago QR Simple.',
                                      style: TextStyle(
                                        color: AppTokens.textMuted,
                                        fontSize: 12,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppTokens.alibabaAccent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.layers_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _KineticQuickTile(
                              eyebrow: 'SUCURSAL ÚNICA',
                              title: 'Cochabamba',
                              subtitle: 'Envíos a toda Bolivia',
                              icon: Icons.local_shipping_rounded,
                              accent: AppTokens.voltAccent,
                              onTap: _showNationalShippingInfo,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _KineticQuickTile(
                              eyebrow: 'NUEVO DROP',
                              title: 'Edición 2026',
                              subtitle: 'Tenis & Heavyweight',
                              icon: Icons.bolt_rounded,
                              accent: AppTokens.savingsEmerald,
                              onTap: () => _openProductDetail(
                                products.length > 2
                                    ? products[2]
                                    : products.first,
                                heroPrefix: 'quick',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STOCK COCHABAMBA // ENVÍOS NACIONALES',
                          style: AppTokens.monoTelemetry(
                            fontSize: 10,
                            color: AppTokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'CATÁLOGO EN MOVIMIENTO',
                          style: AppTokens.editorialSerif(fontSize: 22),
                        ),
                      ],
                    ),
                    Text(
                      '${products.length} ÍTEMS',
                      style: AppTokens.monoTelemetry(
                        fontSize: 10.5,
                        color: AppTokens.voltAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 124),
              sliver: SliverList.separated(
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return ScrollReveal3DCard(
                    scrollController: _homeScrollController,
                    child: GsapPressable(
                      onTap: () =>
                          _openProductDetail(product, heroPrefix: 'feed'),
                      child: GlassSurface(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'feed_${product.sku}',
                              child: SizedBox(
                                width: 104,
                                height: 112,
                                child: NoelitoFastImage(
                                  galleryUrls: product.galleryUrls,
                                  autoPlayInterval: const Duration(
                                    milliseconds: 2200,
                                  ),
                                  fallbackIcon: product.previewIcon,
                                  targetCacheWidthPx: 360,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${product.category.toUpperCase()} •${product.sku}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTokens.monoTelemetry(
                                            fontSize: 9.5,
                                            color: AppTokens.voltAccent,
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: product.colors.map((c) {
                                          return Container(
                                            width: 10,
                                            height: 10,
                                            margin: const EdgeInsets.only(
                                              left: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.colorHex,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white54,
                                                width: 0.8,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTokens.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.fabricSpec,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTokens.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            'Bs. ${product.basePriceInBob.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '6+: Bs.${product.wholesalePriceInBob.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              color: AppTokens.savingsEmerald,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: AppTokens.elevatedSurface,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: AppTokens.borderBright,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.add_rounded,
                                          color: AppTokens.voltAccent,
                                          size: 16,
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
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KineticSliverHeroDelegate extends SliverPersistentHeaderDelegate {
  final double topPadding;
  final ApparelProduct featuredProduct;
  final List<String> heroGalleryUrls;
  final int cartBadgeCount;
  final bool isLiveCloud;
  final VoidCallback onBranchBadgeTap;
  final VoidCallback onOpenCollection;
  final VoidCallback onOpenCart;
  final VoidCallback onInspectHero;

  const _KineticSliverHeroDelegate({
    required this.topPadding,
    required this.featuredProduct,
    required this.heroGalleryUrls,
    required this.cartBadgeCount,
    required this.isLiveCloud,
    required this.onBranchBadgeTap,
    required this.onOpenCollection,
    required this.onOpenCart,
    required this.onInspectHero,
  });

  @override
  double get minExtent => topPadding + 68.0;

  @override
  double get maxExtent => topPadding + 340.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final double range = maxExtent - minExtent;
    final double t = (shrinkOffset / range).clamp(0.0, 1.0);
    final double eased = AppTokens.gsapPower3Out.transform(t);
    final double heroFade = (1.0 - (eased * 1.45)).clamp(0.0, 1.0);
    final double compactBarOpacity = ((eased - 0.55) / 0.45).clamp(0.0, 1.0);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Transform.scale(
              scale: 1.04 + (eased * 0.16),
              child: Transform.translate(
                offset: Offset(0, -eased * 44.0),
                child: Hero(
                  tag: 'hero_${featuredProduct.sku}',
                  child: NoelitoFastImage(
                    galleryUrls: heroGalleryUrls,
                    autoPlayInterval: const Duration(milliseconds: 2400),
                    fallbackIcon: featuredProduct.previewIcon,
                    targetCacheWidthPx: 1000,
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTokens.obsidianCanvas.withValues(
                      alpha: 0.52 + (0.44 * eased),
                    ),
                    AppTokens.obsidianCanvas.withValues(
                      alpha: 0.25 + (0.72 * eased),
                    ),
                    AppTokens.obsidianCanvas,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
          ),
          if (heroFade > 0.02)
            Positioned(
              left: 20,
              right: 20,
              bottom: 22 + (eased * 24),
              child: Opacity(
                opacity: heroFade,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KineticPulseDot(
                          color: isLiveCloud
                              ? AppTokens.savingsEmerald
                              : AppTokens.voltAccent,
                          size: 7,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'COCHABAMBA // ${isLiveCloud ? 'ENVÍOS A TODA BOLIVIA' : '2026'}',
                          style: AppTokens.monoTelemetry(
                            fontSize: 10.5,
                            color: AppTokens.voltAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Transform.translate(
                      offset: Offset(-eased * 48, 0),
                      child: Text(
                        'NOELITO',
                        style: AppTokens.editorialSerif(
                          fontSize: 42,
                          height: 0.92,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(eased * 56, 0),
                      child: Row(
                        children: [
                          Text(
                            'STREET',
                            style: AppTokens.editorialSerif(
                              fontSize: 42,
                              color: AppTokens.voltAccent,
                              height: 0.92,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppTokens.borderBright),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'DROP 04',
                              style: AppTokens.monoTelemetry(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        GsapPressable(
                          onTap: onInspectHero,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 11,
                            ),
                            decoration: const BoxDecoration(
                              color: AppTokens.voltAccent,
                              borderRadius: AppTokens.radiusPill,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'VER DROP EN 3D',
                                  style: TextStyle(
                                    color: AppTokens.textDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  Icons.north_east_rounded,
                                  color: AppTokens.textDark,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GsapPressable(
                          onTap: onOpenCollection,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: AppTokens.radiusPill,
                              border: Border.all(color: AppTokens.borderBright),
                            ),
                            child: const Text(
                              'Colecciones',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 120),
                  opacity: compactBarOpacity > 0.05 ? compactBarOpacity : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.obsidianCanvas.withValues(alpha: 0.78),
                      borderRadius: AppTokens.radiusPill,
                      border: Border.all(
                        color: compactBarOpacity > 0.5
                            ? AppTokens.voltAccent.withValues(alpha: 0.5)
                            : AppTokens.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'NOELITO',
                          style: AppTokens.monoTelemetry(
                            fontSize: 11.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          ' // SHOP',
                          style: AppTokens.monoTelemetry(
                            fontSize: 11.5,
                            color: AppTokens.voltAccent,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                GsapPressable(
                  onTap: onBranchBadgeTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.obsidianCanvas.withValues(alpha: 0.78),
                      borderRadius: AppTokens.radiusPill,
                      border: Border.all(color: AppTokens.borderBright),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppTokens.voltAccent,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'CBBA • BO',
                          style: AppTokens.monoTelemetry(
                            fontSize: 10.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                EditorialCircleButton(
                  icon: Icons.shopping_bag_outlined,
                  size: 40,
                  iconSize: 18,
                  backgroundColor: AppTokens.obsidianCanvas.withValues(
                    alpha: 0.82,
                  ),
                  iconColor: Colors.white,
                  showNotificationDot: cartBadgeCount > 0,
                  onTap: onOpenCart,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _KineticSliverHeroDelegate oldDelegate) {
    return oldDelegate.cartBadgeCount != cartBadgeCount ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.isLiveCloud != isLiveCloud ||
        oldDelegate.heroGalleryUrls.length != heroGalleryUrls.length ||
        (heroGalleryUrls.isNotEmpty &&
            oldDelegate.heroGalleryUrls.isNotEmpty &&
            oldDelegate.heroGalleryUrls.first != heroGalleryUrls.first);
  }
}

class _KineticQuickTile extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _KineticQuickTile({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GsapPressable(
      onTap: onTap,
      child: GlassSurface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  eyebrow,
                  style: AppTokens.monoTelemetry(fontSize: 9, color: accent),
                ),
                Icon(icon, size: 18, color: accent),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTokens.textPrimary,
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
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
    );
  }
}

class _KineticFloatingDock extends StatelessWidget {
  final int selectedIndex;
  final int cartBadgeCount;
  final ValueChanged<int> onTabSelected;

  const _KineticFloatingDock({
    required this.selectedIndex,
    required this.cartBadgeCount,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.bolt_rounded, label: 'Tienda'),
      (icon: Icons.grid_view_rounded, label: 'Drops'),
      (icon: Icons.shopping_bag_rounded, label: 'Bolsa'),
      (icon: Icons.person_rounded, label: 'Cuenta'),
    ];

    final double alignmentX =
        -1.0 + (selectedIndex * (2.0 / (items.length - 1)));

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xF012141C),
            borderRadius: AppTokens.radiusPill,
            border: Border.all(color: AppTokens.borderBright, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.65),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(alignmentX, 0),
                duration: const Duration(milliseconds: 280),
                curve: AppTokens.gsapPower3Out,
                child: FractionallySizedBox(
                  widthFactor: 1 / items.length,
                  heightFactor: 1.0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppTokens.voltAccent,
                      borderRadius: AppTokens.radiusPill,
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == selectedIndex;
                  final isBag = index == 2;

                  return Expanded(
                    child: GsapPressable(
                      onTap: () => onTabSelected(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                item.icon,
                                size: 20,
                                color: isSelected
                                    ? AppTokens.textDark
                                    : AppTokens.textMuted,
                              ),
                              if (isBag && cartBadgeCount > 0)
                                Positioned(
                                  right: -9,
                                  top: -5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppTokens.textDark
                                          : AppTokens.primaryCrimson,
                                      borderRadius: AppTokens.radiusPill,
                                    ),
                                    child: Text(
                                      '$cartBadgeCount',
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppTokens.voltAccent
                                            : Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppTokens.textDark
                                  : AppTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
