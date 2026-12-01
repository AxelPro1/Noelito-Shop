// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../domain/models/apparel_models.dart';

class AlibabaVariantMatrixSheet extends StatefulWidget {
  final ApparelProduct product;
  final int initialQuantity;
  final ValueChanged<CartLineItem> onConfirmSelection;

  const AlibabaVariantMatrixSheet({
    super.key,
    required this.product,
    required this.initialQuantity,
    required this.onConfirmSelection,
  });

  @override
  State<AlibabaVariantMatrixSheet> createState() =>
      _AlibabaVariantMatrixSheetState();
}

class _AlibabaVariantMatrixSheetState extends State<AlibabaVariantMatrixSheet> {
  late ColorVariant _selectedColor;
  late final Map<String, int> _quantitiesBySize;

  @override
  void initState() {
    super.initState();
    _selectedColor = widget.product.colors.first;
    _quantitiesBySize = {
      for (final size in widget.product.availableSizes) size: 0,
    };
    _quantitiesBySize[widget.product.availableSizes.first] =
        widget.initialQuantity;
  }

  int get _totalUnitsSelected =>
      _quantitiesBySize.values.fold(0, (sum, q) => sum + q);

  @override
  Widget build(BuildContext context) {
    final int totalUnits = _totalUnitsSelected;
    final double activeUnitPrice = widget.product.calculateUnitPriceForQuantity(
      totalUnits,
    );
    final double totalBob = activeUnitPrice * totalUnits;
    final double progress = (totalUnits / 6.0).clamp(0.0, 1.0);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppTokens.obsidianCanvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: AppTokens.borderBright)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CONFIGURADOR DE LOTE // ${widget.product.sku}',
                            style: AppTokens.monoTelemetry(
                              fontSize: 9.5,
                              color: AppTokens.voltAccent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'TALLAS & COLOR',
                            style: AppTokens.editorialSerif(fontSize: 22),
                          ),
                        ],
                      ),
                      EditorialCircleButton(
                        icon: Icons.close_rounded,
                        size: 36,
                        iconSize: 18,
                        backgroundColor: AppTokens.elevatedSurface,
                        iconColor: Colors.white,
                        onTap: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Colores
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.product.colors.map((color) {
                      final isSelected = color.id == _selectedColor.id;
                      return GsapPressable(
                        onTap: () => setState(() => _selectedColor = color),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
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
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: color.colorHex,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTokens.textDark
                                        : Colors.white54,
                                    width: 1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                color.name,
                                style: TextStyle(
                                  color: isSelected
                                      ? AppTokens.textDark
                                      : AppTokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Barra de progreso hacia descuento mayorista
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        totalUnits >= 6
                            ? 'TARIFA MAYORISTA 6+ ACTIVA'
                            : totalUnits >= 3
                            ? 'TARIFA 3+ ACTIVA • FALTAN ${6 - totalUnits} PARA 6+'
                            : 'COMBINA 3+ UDS PARA BAJAR PRECIO',
                        style: AppTokens.monoTelemetry(
                          fontSize: 9.5,
                          color: totalUnits >= 3
                              ? AppTokens.voltAccent
                              : AppTokens.savingsEmerald,
                        ),
                      ),
                      Text(
                        '$totalUnits / 6',
                        style: AppTokens.monoTelemetry(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: AppTokens.radiusPill,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: const Duration(milliseconds: 260),
                      curve: AppTokens.gsapPower3Out,
                      builder: (context, val, _) {
                        return LinearProgressIndicator(
                          value: val,
                          minHeight: 5,
                          backgroundColor: AppTokens.elevatedSurface,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTokens.voltAccent,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filas de Tallas
                  ...List.generate(widget.product.availableSizes.length, (idx) {
                    final size = widget.product.availableSizes[idx];
                    final qty = _quantitiesBySize[size] ?? 0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: GlassSurface(
                        borderRadius: AppTokens.radiusInner,
                        glowColor: qty > 0 ? AppTokens.voltAccent : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: qty > 0
                                    ? AppTokens.voltAccent
                                    : AppTokens.elevatedSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                size,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: qty > 0
                                      ? AppTokens.textDark
                                      : Colors.white,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Bs. ${activeUnitPrice.toStringAsFixed(0)} / ud.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTokens.textMuted,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            GsapPressable(
                              onTap: qty > 0
                                  ? () {
                                      HapticFeedback.lightImpact();
                                      setState(
                                        () => _quantitiesBySize[size] = qty - 1,
                                      );
                                    }
                                  : null,
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.remove_circle_outline,
                                  size: 20,
                                  color: AppTokens.textMuted,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 30,
                              child: Text(
                                '$qty',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: qty > 0
                                      ? AppTokens.voltAccent
                                      : AppTokens.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            GsapPressable(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                setState(
                                  () => _quantitiesBySize[size] = qty + 1,
                                );
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.add_circle_outline,
                                  size: 20,
                                  color: AppTokens.voltAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Pie de Confirmación
          Container(
            decoration: const BoxDecoration(
              color: AppTokens.cardSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: AppTokens.borderSubtle)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.paddingOf(context).bottom + 16,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalUnits UDS SELECCIONADAS',
                      style: AppTokens.monoTelemetry(
                        fontSize: 9.5,
                        color: AppTokens.textMuted,
                      ),
                    ),
                    Text(
                      'Bs. ${totalBob.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppTokens.voltAccent,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                GsapPressable(
                  onTap: totalUnits > 0
                      ? () {
                          final cleanMap = Map<String, int>.fromEntries(
                            _quantitiesBySize.entries.where((e) => e.value > 0),
                          );
                          widget.onConfirmSelection(
                            CartLineItem(
                              product: widget.product,
                              colorName: _selectedColor.name,
                              quantitiesBySize: cleanMap,
                            ),
                          );
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: totalUnits > 0
                          ? AppTokens.voltAccent
                          : AppTokens.elevatedSurface,
                      borderRadius: AppTokens.radiusPill,
                    ),
                    child: Text(
                      'AGREGAR A BOLSA',
                      style: TextStyle(
                        color: totalUnits > 0
                            ? AppTokens.textDark
                            : AppTokens.textMuted,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        letterSpacing: 0.5,
                      ),
                    ),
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
