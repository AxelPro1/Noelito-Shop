// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../../admin/domain/store_admin_controller.dart';
import '../../../catalog/domain/models/apparel_models.dart';
import '../../../checkout/domain/models/order_payment_models.dart';
import '../../../checkout/presentation/widgets/qr_simple_payment_sheet.dart';

class CartScreen extends StatefulWidget {
  final List<CartLineItem> items;
  final BoliviaCity selectedCity;
  final QrPaymentAsset? activeQrAsset;
  final void Function(int index, bool value) onToggleCareProtection;
  final ValueChanged<int> onRemoveItem;
  final Future<ConfirmedOrderReceipt> Function(
    DeliveryFulfillmentMode fulfillmentMode,
  )
  onSubmitQrOrder;
  final ValueChanged<ConfirmedOrderReceipt> onOrderConfirmed;
  final VoidCallback onReturnToStore;

  const CartScreen({
    super.key,
    required this.items,
    required this.selectedCity,
    this.activeQrAsset,
    required this.onToggleCareProtection,
    required this.onRemoveItem,
    required this.onSubmitQrOrder,
    required this.onOrderConfirmed,
    required this.onReturnToStore,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const List<({String name, String code})> _boliviaDepartments = [
    (name: 'Cochabamba', code: 'CBBA'),
    (name: 'Santa Cruz', code: 'SCZ'),
    (name: 'La Paz', code: 'LPZ'),
    (name: 'Oruro', code: 'ORU'),
    (name: 'Potosí', code: 'PTS'),
    (name: 'Chuquisaca', code: 'CHQ'),
    (name: 'Tarija', code: 'TJA'),
    (name: 'Beni', code: 'BEN'),
    (name: 'Pando', code: 'PND'),
  ];

  final ScrollController _scrollController = ScrollController();
  String _selectedDepartment = 'Cochabamba';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectDepartment(String department) {
    if (_selectedDepartment == department) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedDepartment = department);
  }

  void _openQrSimpleCheckout(double subtotalBob) {
    if (widget.items.isEmpty) return;
    HapticFeedback.mediumImpact();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QrSimplePaymentSheet(
        items: List<CartLineItem>.unmodifiable(widget.items),
        selectedCity: widget.selectedCity,
        shippingDepartment: _selectedDepartment,
        totalAmountInBob: subtotalBob,
        activeQrAsset: widget.activeQrAsset,
        onSubmitOrder: widget.onSubmitQrOrder,
        onPaymentConfirmed: widget.onOrderConfirmed,
        onReturnToStore: widget.onReturnToStore,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double subtotalBob = widget.items.fold(
      0.0,
      (sum, item) => sum + item.subtotalInBob,
    );
    final int totalUnits = widget.items.fold(
      0,
      (sum, item) => sum + item.totalUnits,
    );
    final double topInset = MediaQuery.paddingOf(context).top;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final bool isLocalCochabamba = _selectedDepartment == 'Cochabamba';

    return KineticGridBackdrop(
      scrollController: _scrollController,
      accentGlow: AppTokens.voltAccent,
      child: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, topInset + 14, 18, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const KineticPulseDot(
                                  color: AppTokens.voltAccent,
                                  size: 6.5,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'SUCURSAL CBBA // ENVÍOS A TODA BOLIVIA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTokens.monoTelemetry(
                                      fontSize: 10,
                                      color: AppTokens.voltAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'TU BOLSA',
                              style: AppTokens.editorialSerif(fontSize: 30),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.elevatedSurface,
                          borderRadius: AppTokens.radiusPill,
                          border: Border.all(color: AppTokens.borderBright),
                        ),
                        child: Text(
                          '$totalUnits UDS',
                          style: AppTokens.monoTelemetry(
                            fontSize: 10.5,
                            color: AppTokens.voltAccent,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (widget.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 90),
                      child: GlassSurface(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: AppTokens.voltAccent.withValues(
                                  alpha: 0.14,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTokens.voltAccent.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.shopping_bag_outlined,
                                size: 28,
                                color: AppTokens.voltAccent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'BOLSA VACÍA',
                              style: AppTokens.editorialSerif(fontSize: 22),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Agrega tus tenis o lotes streetwear. Despachamos desde Cochabamba a los 9 departamentos de Bolivia.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTokens.textMuted,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 18),
                            GsapPressable(
                              onTap: widget.onReturnToStore,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 12,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppTokens.voltAccent,
                                  borderRadius: AppTokens.radiusPill,
                                ),
                                child: const Text(
                                  'EXPLORAR DROPS',
                                  style: TextStyle(
                                    color: AppTokens.textDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else ...[
                // Selector de Departamento de Envío (9 departamentos de Bolivia)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: GlassSurface(
                      padding: const EdgeInsets.all(16),
                      glowColor: AppTokens.voltAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.local_shipping_rounded,
                                color: AppTokens.voltAccent,
                                size: 17,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'DEPARTAMENTO DE ENVÍO (BOLIVIA)',
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 10,
                                    color: AppTokens.voltAccent,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isLocalCochabamba
                                ? 'Entrega local en Cochabamba o recojo en nuestra sucursal.'
                                : 'Envío nacional desde Cochabamba hacia $_selectedDepartment (flota o courier).',
                            style: const TextStyle(
                              color: AppTokens.textMuted,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _boliviaDepartments.map((dept) {
                              final isSelected =
                                  dept.name == _selectedDepartment;
                              return GsapPressable(
                                onTap: () => _selectDepartment(dept.name),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTokens.voltAccent
                                        : AppTokens.obsidianCanvas,
                                    borderRadius: AppTokens.radiusPill,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTokens.voltAccent
                                          : AppTokens.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isSelected) ...[
                                        const Icon(
                                          Icons.location_on_rounded,
                                          size: 13,
                                          color: AppTokens.textDark,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        dept.name,
                                        style: TextStyle(
                                          color: isSelected
                                              ? AppTokens.textDark
                                              : Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w900
                                              : FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 205),
                  sliver: SliverList.separated(
                    itemCount: widget.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = widget.items[index];
                      final sizeBreakdown = item.quantitiesBySize.entries
                          .map((e) => '${e.key}×${e.value}')
                          .join(' • ');

                      return ScrollReveal3DCard(
                        scrollController: _scrollController,
                        child: GlassSurface(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 78,
                                    height: 84,
                                    child: NoelitoFastImage(
                                      galleryUrls: item.product.galleryUrls,
                                      autoPlayInterval: const Duration(
                                        milliseconds: 2000,
                                      ),
                                      fallbackIcon: item.product.previewIcon,
                                      targetCacheWidthPx: 300,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${item.product.sku} //${item.colorName.toUpperCase()}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTokens.monoTelemetry(
                                                  fontSize: 9.5,
                                                  color: AppTokens.voltAccent,
                                                ),
                                              ),
                                            ),
                                            GsapPressable(
                                              onTap: () =>
                                                  widget.onRemoveItem(index),
                                              child: const Padding(
                                                padding: EdgeInsets.all(4),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  color: AppTokens.textMuted,
                                                  size: 18,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.product.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppTokens.textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            height: 1.2,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTokens.elevatedSurface,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            'TALLAS: $sizeBreakdown',
                                            style: AppTokens.monoTelemetry(
                                              fontSize: 9.5,
                                              color: AppTokens.textPrimary,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Bs. ${item.subtotalInBob.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 18,
                                                color: AppTokens.voltAccent,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              'Bs. ${item.activeUnitPriceInBob.toStringAsFixed(0)} / ud',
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
                              const Divider(
                                color: AppTokens.borderSubtle,
                                height: 20,
                              ),
                              GsapPressable(
                                onTap: () => widget.onToggleCareProtection(
                                  index,
                                  !item.hasCareProtection,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.hasCareProtection
                                          ? Icons.check_circle_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      size: 18,
                                      color: item.hasCareProtection
                                          ? AppTokens.voltAccent
                                          : AppTokens.textMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${item.product.careAddOnTitle} (+Bs.${item.product.careAddOnPriceInBob.toStringAsFixed(0)})',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTokens.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),

          if (widget.items.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: bottomInset + 88,
              child: GlassSurface(
                borderRadius: BorderRadius.circular(24),
                tintColor: const Color(0xF512141C),
                glowColor: AppTokens.voltAccent,
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ENVÍO: ${_selectedDepartment.toUpperCase()}',
                          style: AppTokens.monoTelemetry(
                            fontSize: 9,
                            color: AppTokens.voltAccent,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Bs. ${subtotalBob.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: GsapPressable(
                        onTap: () => _openQrSimpleCheckout(subtotalBob),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppTokens.voltAccent,
                            borderRadius: AppTokens.radiusPill,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                color: AppTokens.textDark,
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'PAGAR CON QR',
                                style: TextStyle(
                                  color: AppTokens.textDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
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
        ],
      ),
    );
  }
}
