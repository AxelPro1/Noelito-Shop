// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../../core/widgets/noelito_fast_image.dart';
import '../../../admin/domain/store_admin_controller.dart';
import '../../../auth/presentation/customer_auth_screen.dart';
import '../../../catalog/domain/models/apparel_models.dart';
import '../../domain/models/order_payment_models.dart';

class QrSimplePaymentSheet extends StatefulWidget {
  final List<CartLineItem> items;
  final BoliviaCity selectedCity;
  final String shippingDepartment;
  final double totalAmountInBob;
  final QrPaymentAsset? activeQrAsset;
  final Future<ConfirmedOrderReceipt> Function(
    DeliveryFulfillmentMode fulfillmentMode,
  )
  onSubmitOrder;
  final ValueChanged<ConfirmedOrderReceipt> onPaymentConfirmed;
  final VoidCallback onReturnToStore;

  const QrSimplePaymentSheet({
    super.key,
    required this.items,
    required this.selectedCity,
    this.shippingDepartment = 'Cochabamba',
    required this.totalAmountInBob,
    this.activeQrAsset,
    required this.onSubmitOrder,
    required this.onPaymentConfirmed,
    required this.onReturnToStore,
  });

  @override
  State<QrSimplePaymentSheet> createState() => _QrSimplePaymentSheetState();
}

class _QrSimplePaymentSheetState extends State<QrSimplePaymentSheet> {
  static const int _qrValidityDurationSeconds = 900;
  static const List<String> _boliviaBanks = [
    'BNB',
    'Banco Unión',
    'BCP',
    'BMSC',
    'Bisa',
    'Ganadero',
  ];

  final ImagePicker _imagePicker = ImagePicker();
  final GlobalKey _qrBoundaryKey = GlobalKey();
  final TextEditingController _whatsappController = TextEditingController();

  Timer? _countdownTimer;
  late String _previewReferenceCode;
  late String _qrPayloadData;
  int _lastRemainingSeconds = _qrValidityDurationSeconds;
  DeliveryFulfillmentMode _fulfillmentMode =
      DeliveryFulfillmentMode.expressDelivery;
  QrPaymentViewState _viewState = const QrPaymentAwaitingTransfer(
    remainingSeconds: _qrValidityDurationSeconds,
  );
  bool _hasCopiedReference = false;
  bool _isDownloadingQr = false;
  bool _qrDownloaded = false;
  String? _submissionErrorMessage;

  Uint8List? _receiptBytes;
  String? _receiptFileName;

  int get _totalUnits =>
      widget.items.fold(0, (sum, item) => sum + item.totalUnits);

  bool get _isUserLoggedIn {
    if (!SupabaseConfig.isConfigured) return true;
    return Supabase.instance.client.auth.currentUser != null;
  }

  bool get _isLocalCochabamba => widget.shippingDepartment == 'Cochabamba';

  String get _cleanedWhatsappDigits =>
      _whatsappController.text.replaceAll(RegExp(r'[^0-9]'), '');

  bool get _hasValidWhatsapp => _cleanedWhatsappDigits.length >= 8;

  String get _formattedWhatsappForStorage {
    final digits = _cleanedWhatsappDigits;
    if (digits.startsWith('591') && digits.length >= 11) {
      return '+$digits';
    }
    if (digits.length == 8) {
      return '+591$digits';
    }
    return '+$digits';
  }

  @override
  void initState() {
    super.initState();
    _initializeNewQrSession();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _whatsappController.dispose();
    super.dispose();
  }

  void _initializeNewQrSession() {
    _countdownTimer?.cancel();
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 9000) + 1000;
    _previewReferenceCode = 'NL-CBBA-$suffix';
    _qrPayloadData =
        'NOELITO_SHOP|BO|BOB|${widget.totalAmountInBob.toStringAsFixed(2)}|$_previewReferenceCode';
    _lastRemainingSeconds = _qrValidityDurationSeconds;

    setState(() {
      _hasCopiedReference = false;
      _submissionErrorMessage = null;
      _viewState = const QrPaymentAwaitingTransfer(
        remainingSeconds: _qrValidityDurationSeconds,
      );
    });

    _startCountdownTimer();
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final current = _viewState;
      if (current is! QrPaymentAwaitingTransfer) {
        timer.cancel();
        return;
      }
      if (current.remainingSeconds <= 1) {
        timer.cancel();
        _lastRemainingSeconds = 0;
        setState(() => _viewState = const QrPaymentExpired());
        return;
      }
      _lastRemainingSeconds = current.remainingSeconds - 1;
      setState(() {
        _viewState = QrPaymentAwaitingTransfer(
          remainingSeconds: _lastRemainingSeconds,
        );
      });
    });
  }

  Future<void> _copyReferenceCode() async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _previewReferenceCode));
    if (!mounted) return;
    setState(() => _hasCopiedReference = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _hasCopiedReference = false);
  }

  Future<void> _downloadQrToGallery() async {
    if (_isDownloadingQr) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isDownloadingQr = true;
      _submissionErrorMessage = null;
    });

    try {
      final renderObject = _qrBoundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw Exception('No se pudo capturar la imagen del código QR.');
      }

      final image = await renderObject.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      if (byteData == null) {
        throw Exception('No se pudo generar la imagen PNG del código QR.');
      }

      final pngBytes = byteData.buffer.asUint8List();

      await Gal.putImageBytes(
        pngBytes,
        name: 'NoelitoShop_QR_$_previewReferenceCode',
      );

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _qrDownloaded = true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTokens.cardSurface,
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Código QR guardado en tu galería. Ya puedes abrir tu app bancaria para pagarlo.',
            style: TextStyle(
              color: AppTokens.voltAccent,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      );

      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      setState(() => _qrDownloaded = false);
    } catch (error) {
      if (!mounted) return;
      final cleanError = error.toString().replaceFirst('Exception: ', '');
      setState(() {
        _submissionErrorMessage = 'No se pudo descargar el QR: $cleanError';
      });
    } finally {
      if (mounted) {
        setState(() => _isDownloadingQr = false);
      }
    }
  }

  Future<void> _openAuthFromCheckout({required bool registerMode}) async {
    HapticFeedback.mediumImpact();
    final ok = await CustomerAuthScreen.requireAuth(
      context,
      initialRegisterMode: registerMode,
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _submissionErrorMessage = null);
    }
  }

  Future<void> _pickReceiptImage() async {
    if (!_isUserLoggedIn) {
      HapticFeedback.heavyImpact();
      setState(() {
        _submissionErrorMessage = 'Tu cuenta no está registrada. Necesitas registrarte primero para poder continuar con el proceso de pago.';
      });
      return;
    }

    HapticFeedback.selectionClick();
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _receiptBytes = bytes;
        _receiptFileName = picked.name;
        _submissionErrorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submissionErrorMessage =
            'No se pudo abrir la galería para seleccionar el comprobante.';
      });
    }
  }

  Future<String?> _uploadReceiptToSupabase() async {
    if (!SupabaseConfig.isConfigured || _receiptBytes == null) return null;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw Exception(
        'Tu cuenta no está registrada. Necesitas registrarte primero para poder continuar con el proceso de pago.',
      );
    }

    final rawName = _receiptFileName ?? 'comprobante.jpg';
    final ext = rawName.contains('.')
        ? rawName.split('.').last.toLowerCase()
        : 'jpg';
    final storagePath =
        '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await client.storage
        .from('payment-receipts')
        .uploadBinary(
          storagePath,
          _receiptBytes!,
          fileOptions: FileOptions(
            contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
            upsert: false,
          ),
        );

    return client.storage.from('payment-receipts').getPublicUrl(storagePath);
  }

  Future<void> _verifyQrTransfer() async {
    if (_viewState is! QrPaymentAwaitingTransfer) return;

    // 1. Verificar cuenta registrada y sesión obligatoria
    if (!_isUserLoggedIn) {
      HapticFeedback.heavyImpact();
      setState(() {
        _submissionErrorMessage = 'Tu cuenta no está registrada. Necesitas registrarte primero para poder continuar con el proceso de pago.';
      });
      final loggedIn = await CustomerAuthScreen.requireAuth(
        context,
        initialRegisterMode: true,
      );
      if (!mounted) return;
      if (!loggedIn || !_isUserLoggedIn) {
        return;
      }
      setState(() => _submissionErrorMessage = null);
    }

    // 2. Exigir número de WhatsApp válido para coordinar el envío
    if (!_hasValidWhatsapp) {
      HapticFeedback.heavyImpact();
      setState(() {
        _submissionErrorMessage = 'Ingresa un número de WhatsApp válido (mínimo 8 dígitos) para coordinar el envío de tu compra.';
      });
      return;
    }

    // 3. Exigir comprobante de pago adjunto
    if (_receiptBytes == null) {
      HapticFeedback.heavyImpact();
      setState(() {
        _submissionErrorMessage = 'Sube la captura o foto de tu comprobante de pago antes de registrar la orden.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    _countdownTimer?.cancel();
    setState(() {
      _submissionErrorMessage = null;
      _viewState = const QrPaymentVerifying();
    });

    try {
      final receiptUrl = await _uploadReceiptToSupabase();
      final effectiveFulfillment = _isLocalCochabamba
          ? _fulfillmentMode
          : DeliveryFulfillmentMode.expressDelivery;
      final receipt = await widget.onSubmitOrder(effectiveFulfillment);

      if (SupabaseConfig.isConfigured) {
        final client = Supabase.instance.client;
        final userId = client.auth.currentUser?.id;
        if (userId != null) {
          final updateData = <String, dynamic>{
            'customer_whatsapp': _formattedWhatsappForStorage,
            'shipping_department': widget.shippingDepartment,
          };
          if (receiptUrl != null) {
            updateData['payment_receipt_url'] = receiptUrl;
          }

          await client
              .from('orders')
              .update(updateData)
              .eq('order_code', receipt.orderCode)
              .eq('user_id', userId);
        }
      }

      if (!mounted) return;

      HapticFeedback.heavyImpact();
      setState(() => _viewState = QrPaymentConfirmed(receipt: receipt));
      widget.onPaymentConfirmed(receipt);
    } catch (error) {
      if (!mounted) return;
      final cleanError = error.toString().replaceFirst('Exception: ', '');
      setState(() {
        _submissionErrorMessage = cleanError;
        _viewState = QrPaymentAwaitingTransfer(
          remainingSeconds: _lastRemainingSeconds.clamp(30, 900),
        );
      });
      _startCountdownTimer();
    }
  }

  String _formatCountdown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: AppTokens.obsidianCanvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: AppTokens.borderBright)),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: AppTokens.gsapPower3Out,
          child: switch (_viewState) {
            QrPaymentAwaitingTransfer(:final remainingSeconds) =>
              _buildAwaitingTransferView(remainingSeconds),
            QrPaymentVerifying() => _buildVerifyingView(),
            QrPaymentConfirmed(:final receipt) => _buildConfirmedReceiptView(
              receipt,
            ),
            QrPaymentExpired() => _buildExpiredView(),
          },
        ),
      ),
    );
  }

  Widget _buildAwaitingTransferView(int remainingSeconds) {
    final activeQr = widget.activeQrAsset;
    final hasReceipt = _receiptBytes != null;
    final hasWhatsapp = _hasValidWhatsapp;
    final loggedIn = _isUserLoggedIn;
    final canSubmit = loggedIn && hasWhatsapp && hasReceipt;

    return Column(
      key: const ValueKey('awaiting_qr'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const KineticPulseDot(
                                color: AppTokens.voltAccent,
                                size: 6,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'SUCURSAL CBBA → ${widget.shippingDepartment.toUpperCase()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 9.5,
                                    color: AppTokens.voltAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'PAGO QR SIMPLE',
                            style: AppTokens.editorialSerif(fontSize: 24),
                          ),
                        ],
                      ),
                    ),
                    EditorialCircleButton(
                      icon: Icons.close_rounded,
                      size: 38,
                      iconSize: 18,
                      backgroundColor: AppTokens.elevatedSurface,
                      iconColor: Colors.white,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),

                if (!loggedIn) ...[
                  const SizedBox(height: 14),
                  GlassSurface(
                    padding: const EdgeInsets.all(15),
                    glowColor: AppTokens.primaryCrimson,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_person_rounded,
                              color: AppTokens.primaryCrimson,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'CUENTA NO REGISTRADA // ACCESO REQUERIDO',
                                style: AppTokens.monoTelemetry(
                                  fontSize: 9.5,
                                  color: AppTokens.primaryCrimson,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tu cuenta aún no está registrada. Necesitas registrarte primero para poder continuar con el proceso de pago, subir tu comprobante y registrar tu orden.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GsapPressable(
                                onTap: () =>
                                    _openAuthFromCheckout(registerMode: true),
                                child: Container(
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppTokens.voltAccent,
                                    borderRadius: AppTokens.radiusPill,
                                  ),
                                  child: const Text(
                                    'REGISTRARME PRIMERO',
                                    style: TextStyle(
                                      color: AppTokens.textDark,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GsapPressable(
                                onTap: () =>
                                    _openAuthFromCheckout(registerMode: false),
                                child: Container(
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTokens.elevatedSurface,
                                    borderRadius: AppTokens.radiusPill,
                                    border: Border.all(
                                      color: AppTokens.borderBright,
                                    ),
                                  ),
                                  child: const Text(
                                    'INICIAR SESIÓN',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                if (_submissionErrorMessage != null) ...[
                  const SizedBox(height: 12),
                  GlassSurface(
                    padding: const EdgeInsets.all(12),
                    glowColor: AppTokens.primaryCrimson,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppTokens.primaryCrimson,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submissionErrorMessage!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Modalidad de entrega según el departamento elegido
                if (_isLocalCochabamba)
                  Container(
                    height: 46,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTokens.cardSurface,
                      borderRadius: AppTokens.radiusPill,
                      border: Border.all(color: AppTokens.borderSubtle),
                    ),
                    child: Stack(
                      children: [
                        AnimatedAlign(
                          alignment:
                              _fulfillmentMode ==
                                  DeliveryFulfillmentMode.expressDelivery
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          duration: const Duration(milliseconds: 240),
                          curve: AppTokens.gsapPower3Out,
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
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
                          children: DeliveryFulfillmentMode.values.map((mode) {
                            final isSelected = mode == _fulfillmentMode;
                            return Expanded(
                              child: GsapPressable(
                                onTap: () =>
                                    setState(() => _fulfillmentMode = mode),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      mode ==
                                              DeliveryFulfillmentMode
                                                  .expressDelivery
                                          ? Icons.local_shipping_outlined
                                          : Icons.storefront_rounded,
                                      size: 15,
                                      color: isSelected
                                          ? AppTokens.textDark
                                          : AppTokens.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      mode ==
                                              DeliveryFulfillmentMode
                                                  .expressDelivery
                                          ? 'Delivery CBBA'
                                          : 'Recojo CBBA',
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppTokens.textDark
                                            : AppTokens.textMuted,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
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
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTokens.voltAccent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.local_shipping_rounded,
                          color: AppTokens.voltAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Envío nacional desde Cochabamba hacia ${widget.shippingDepartment}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // Tarjeta QR + Botón Descargar QR
                GlassSurface(
                  padding: const EdgeInsets.all(18),
                  glowColor: AppTokens.voltAccent,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.voltAccent.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: AppTokens.radiusPill,
                              border: Border.all(
                                color: AppTokens.voltAccent.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            child: Text(
                              'VENCE ${_formatCountdown(remainingSeconds)}',
                              style: AppTokens.monoTelemetry(
                                fontSize: 10,
                                color: AppTokens.voltAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          GsapPressable(
                            onTap: _copyReferenceCode,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.elevatedSurface,
                                borderRadius: AppTokens.radiusPill,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _hasCopiedReference
                                        ? Icons.check_rounded
                                        : Icons.copy_rounded,
                                    size: 13,
                                    color: _hasCopiedReference
                                        ? AppTokens.savingsEmerald
                                        : AppTokens.textPrimary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _hasCopiedReference
                                        ? 'COPIADO'
                                        : _previewReferenceCode,
                                    style: AppTokens.monoTelemetry(
                                      fontSize: 10,
                                      color: _hasCopiedReference
                                          ? AppTokens.savingsEmerald
                                          : AppTokens.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      RepaintBoundary(
                        key: _qrBoundaryKey,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                width: 196,
                                height: 196,
                                child:
                                    activeQr != null &&
                                        activeQr.imageSource.isNotEmpty
                                    ? NoelitoFastImage(
                                        imageUrl: activeQr.imageSource,
                                        fallbackIcon: Icons.qr_code_2_rounded,
                                        fit: BoxFit.contain,
                                        targetCacheWidthPx: 700,
                                        borderRadius: BorderRadius.circular(12),
                                      )
                                    : CustomPaint(
                                        painter: _DeterministicQrPainter(
                                          payload: _qrPayloadData,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                activeQr != null
                                    ? '${activeQr.bankName.toUpperCase()} • ${activeQr.accountHolder.toUpperCase()}'
                                    : 'NOELITO SHOP • COCHABAMBA',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppTokens.textDark,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                'Bs. ${widget.totalAmountInBob.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppTokens.textDark,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Botón Descargar QR en Galería
                      GsapPressable(
                        onTap: _isDownloadingQr ? null : _downloadQrToGallery,
                        child: Container(
                          width: double.infinity,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _qrDownloaded
                                ? AppTokens.savingsEmerald.withValues(
                                    alpha: 0.18,
                                  )
                                : AppTokens.elevatedSurface,
                            borderRadius: AppTokens.radiusPill,
                            border: Border.all(
                              color: _qrDownloaded
                                  ? AppTokens.savingsEmerald
                                  : AppTokens.voltAccent.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isDownloadingQr)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTokens.voltAccent,
                                  ),
                                )
                              else
                                Icon(
                                  _qrDownloaded
                                      ? Icons.check_circle_rounded
                                      : Icons.download_rounded,
                                  size: 18,
                                  color: _qrDownloaded
                                      ? AppTokens.savingsEmerald
                                      : AppTokens.voltAccent,
                                ),
                              const SizedBox(width: 8),
                              Text(
                                _isDownloadingQr
                                    ? 'GUARDANDO QR...'
                                    : _qrDownloaded
                                    ? 'QR GUARDADO EN GALERÍA'
                                    : 'DESCARGAR QR EN MI CELULAR',
                                style: TextStyle(
                                  color: _qrDownloaded
                                      ? AppTokens.savingsEmerald
                                      : AppTokens.voltAccent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: _boliviaBanks.map((bank) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.elevatedSurface,
                              borderRadius: AppTokens.radiusPill,
                            ),
                            child: Text(
                              bank,
                              style: AppTokens.monoTelemetry(
                                fontSize: 9.5,
                                color: AppTokens.textPrimary,
                                letterSpacing: 0.4,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Sección obligatoria: Número de WhatsApp para coordinar el envío
                GlassSurface(
                  padding: const EdgeInsets.all(16),
                  glowColor: hasWhatsapp
                      ? AppTokens.savingsEmerald
                      : AppTokens.voltAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            hasWhatsapp
                                ? Icons.check_circle_rounded
                                : Icons.chat_rounded,
                            size: 16,
                            color: hasWhatsapp
                                ? AppTokens.savingsEmerald
                                : AppTokens.voltAccent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              hasWhatsapp
                                  ? 'WHATSAPP LISTO PARA ENVÍO'
                                  : 'WHATSAPP DE CONTACTO (OBLIGATORIO)',
                              style: AppTokens.monoTelemetry(
                                fontSize: 9.5,
                                color: hasWhatsapp
                                    ? AppTokens.savingsEmerald
                                    : AppTokens.voltAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Te escribiremos a este número para coordinar el envío a ${widget.shippingDepartment}.',
                        style: const TextStyle(
                          color: AppTokens.textMuted,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _whatsappController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9+\s-]'),
                          ),
                          LengthLimitingTextInputFormatter(15),
                        ],
                        onChanged: (_) => setState(() {
                          if (_submissionErrorMessage != null &&
                              _hasValidWhatsapp) {
                            _submissionErrorMessage = null;
                          }
                        }),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Ej: 71234567',
                          hintStyle: const TextStyle(
                            color: AppTokens.textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          prefixIcon: Container(
                            margin: const EdgeInsets.only(left: 12, right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.savingsEmerald.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_android_rounded,
                                  size: 14,
                                  color: AppTokens.savingsEmerald,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '+591',
                                  style: TextStyle(
                                    color: AppTokens.savingsEmerald,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 0,
                            minHeight: 0,
                          ),
                          filled: true,
                          fillColor: AppTokens.obsidianCanvas,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: hasWhatsapp
                                  ? AppTokens.savingsEmerald.withValues(
                                      alpha: 0.65,
                                    )
                                  : Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppTokens.voltAccent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Sección obligatoria: Subir Comprobante de Pago
                GlassSurface(
                  padding: const EdgeInsets.all(16),
                  glowColor: hasReceipt
                      ? AppTokens.savingsEmerald
                      : AppTokens.alibabaAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            hasReceipt
                                ? Icons.check_circle_rounded
                                : Icons.upload_file_rounded,
                            size: 16,
                            color: hasReceipt
                                ? AppTokens.savingsEmerald
                                : AppTokens.alibabaAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            hasReceipt
                                ? 'COMPROBANTE ADJUNTO'
                                : 'COMPROBANTE DE PAGO (OBLIGATORIO)',
                            style: AppTokens.monoTelemetry(
                              fontSize: 9.5,
                              color: hasReceipt
                                  ? AppTokens.savingsEmerald
                                  : AppTokens.alibabaAccent,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (hasReceipt) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            _receiptBytes!,
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GsapPressable(
                          onTap: _pickReceiptImage,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppTokens.elevatedSurface,
                              borderRadius: AppTokens.radiusPill,
                              border: Border.all(color: AppTokens.borderBright),
                            ),
                            child: const Text(
                              'CAMBIAR COMPROBANTE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'Después de pagar el QR, sube la captura de tu transferencia bancaria para que podamos verificar tu pago.',
                          style: TextStyle(
                            color: AppTokens.textMuted,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        GsapPressable(
                          onTap: _pickReceiptImage,
                          child: Container(
                            width: double.infinity,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppTokens.elevatedSurface,
                              borderRadius: AppTokens.radiusPill,
                              border: Border.all(
                                color: AppTokens.voltAccent.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: AppTokens.voltAccent,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'SUBIR COMPROBANTE DE PAGO',
                                  style: TextStyle(
                                    color: AppTokens.voltAccent,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        Container(
          decoration: const BoxDecoration(
            color: AppTokens.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: AppTokens.borderSubtle)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.paddingOf(context).bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$_totalUnits UDS • DESTINO: ${widget.shippingDepartment.toUpperCase()}',
                    style: AppTokens.monoTelemetry(
                      fontSize: 10,
                      color: AppTokens.textMuted,
                    ),
                  ),
                  Text(
                    'Bs. ${widget.totalAmountInBob.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppTokens.voltAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GsapPressable(
                onTap: _verifyQrTransfer,
                child: Container(
                  width: double.infinity,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: canSubmit
                        ? AppTokens.voltAccent
                        : AppTokens.elevatedSurface,
                    borderRadius: AppTokens.radiusPill,
                    border: canSubmit
                        ? null
                        : Border.all(color: AppTokens.borderBright),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        !loggedIn
                            ? Icons.lock_person_rounded
                            : !hasWhatsapp
                            ? Icons.chat_rounded
                            : hasReceipt
                            ? Icons.verified_rounded
                            : Icons.upload_file_rounded,
                        color: canSubmit
                            ? AppTokens.textDark
                            : AppTokens.textMuted,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        !loggedIn
                            ? 'REGÍSTRATE PRIMERO PARA CONTINUAR'
                            : !hasWhatsapp
                            ? 'INGRESA TU WHATSAPP PARA ENVÍO'
                            : hasReceipt
                            ? 'ENVIAR COMPROBANTE • REGISTRAR'
                            : 'SUBE TU COMPROBANTE PRIMERO',
                        style: TextStyle(
                          color: canSubmit
                              ? AppTokens.textDark
                              : AppTokens.textMuted,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyingView() {
    return Padding(
      key: const ValueKey('verifying_qr'),
      padding: EdgeInsets.fromLTRB(
        28,
        48,
        28,
        MediaQuery.paddingOf(context).bottom + 48,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppTokens.voltAccent,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'SUBIENDO COMPROBANTE',
            style: AppTokens.editorialSerif(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            'Guardando tu comprobante, WhatsApp y destino (${widget.shippingDepartment}) en estado Pendiente a verificar pago...',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTokens.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredView() {
    return Padding(
      key: const ValueKey('expired_qr'),
      padding: EdgeInsets.fromLTRB(
        24,
        36,
        24,
        MediaQuery.paddingOf(context).bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTokens.primaryCrimson.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer_off_outlined,
              color: AppTokens.primaryCrimson,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text('QR EXPIRADO', style: AppTokens.editorialSerif(fontSize: 24)),
          const SizedBox(height: 8),
          const Text(
            'Cada código QR tiene 15 minutos de vigencia por seguridad bancaria. Genera uno nuevo para completar tu compra.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTokens.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          GsapPressable(
            onTap: _initializeNewQrSession,
            child: Container(
              width: double.infinity,
              height: 50,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTokens.voltAccent,
                borderRadius: AppTokens.radiusPill,
              ),
              child: const Text(
                'GENERAR NUEVO QR SIMPLE',
                style: TextStyle(
                  color: AppTokens.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmedReceiptView(ConfirmedOrderReceipt receipt) {
    final formattedTime =
        '${receipt.confirmedAt.hour.toString().padLeft(2, '0')}:${receipt.confirmedAt.minute.toString().padLeft(2, '0')}';

    return Column(
      key: const ValueKey('confirmed_receipt'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 20),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppTokens.alibabaAccent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppTokens.textDark,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'COMPROBANTE ENVIADO',
                style: AppTokens.editorialSerif(fontSize: 24),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTokens.alibabaAccent.withValues(alpha: 0.16),
                  borderRadius: AppTokens.radiusPill,
                  border: Border.all(
                    color: AppTokens.alibabaAccent.withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  'PENDIENTE A VERIFICAR PAGO • $formattedTime HRS',
                  style: AppTokens.monoTelemetry(
                    fontSize: 10,
                    color: AppTokens.alibabaAccent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'En cuanto verifiquemos tu pago, coordinaremos el envío a ${widget.shippingDepartment} por WhatsApp.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTokens.textMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                glowColor: AppTokens.alibabaAccent,
                child: Column(
                  children: [
                    _ReceiptRow(
                      label: 'Código de Orden',
                      value: receipt.orderCode,
                      isHighlighted: true,
                    ),
                    const Divider(color: AppTokens.borderSubtle, height: 18),
                    const _ReceiptRow(
                      label: 'Estado Actual',
                      value: 'Pendiente a verificar pago',
                    ),
                    const SizedBox(height: 8),
                    const _ReceiptRow(
                      label: 'Sucursal Origen',
                      value: 'Cochabamba',
                    ),
                    const SizedBox(height: 8),
                    _ReceiptRow(
                      label: 'Destino de Envío',
                      value: widget.shippingDepartment,
                    ),
                    const SizedBox(height: 8),
                    _ReceiptRow(
                      label: 'WhatsApp Envío',
                      value: _formattedWhatsappForStorage,
                    ),
                    const SizedBox(height: 8),
                    _ReceiptRow(
                      label: 'Unidades',
                      value: '${receipt.totalUnits} prendas / pares',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppTokens.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: AppTokens.borderSubtle)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.paddingOf(context).bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TOTAL REGISTRADO',
                    style: AppTokens.monoTelemetry(
                      fontSize: 10,
                      color: AppTokens.textMuted,
                    ),
                  ),
                  Text(
                    'Bs. ${receipt.totalAmountInBob.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppTokens.voltAccent,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GsapPressable(
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onReturnToStore();
                },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppTokens.voltAccent,
                    borderRadius: AppTokens.radiusPill,
                  ),
                  child: const Text(
                    'VOLVER A LA TIENDA',
                    style: TextStyle(
                      color: AppTokens.textDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlighted;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTokens.textMuted, fontSize: 12),
        ),
        Text(
          value,
          style: TextStyle(
            color: isHighlighted ? AppTokens.voltAccent : AppTokens.textPrimary,
            fontSize: isHighlighted ? 13.5 : 12.5,
            fontWeight: isHighlighted ? FontWeight.w900 : FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DeterministicQrPainter extends CustomPainter {
  final String payload;

  const _DeterministicQrPainter({required this.payload});

  @override
  void paint(Canvas canvas, Size size) {
    const int gridCount = 21;
    final double cellSize = size.width / gridCount;
    final paint = Paint()..color = AppTokens.textDark;

    void drawFinderPattern(int startCol, int startRow) {
      for (int r = 0; r < 7; r++) {
        for (int c = 0; c < 7; c++) {
          final isOuter = r == 0 || r == 6 || c == 0 || c == 6;
          final isInner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          if (isOuter || isInner) {
            canvas.drawRect(
              Rect.fromLTWH(
                (startCol + c) * cellSize,
                (startRow + r) * cellSize,
                cellSize + 0.3,
                cellSize + 0.3,
              ),
              paint,
            );
          }
        }
      }
    }

    bool isInsideFinderZone(int c, int r) {
      final topLeft = c < 8 && r < 8;
      final topRight = c >= gridCount - 8 && r < 8;
      final bottomLeft = c < 8 && r >= gridCount - 8;
      return topLeft || topRight || bottomLeft;
    }

    drawFinderPattern(0, 0);
    drawFinderPattern(gridCount - 7, 0);
    drawFinderPattern(0, gridCount - 7);

    int hash = payload.codeUnits.fold(
      17,
      (acc, unit) => (acc * 31 + unit) & 0x7FFFFFFF,
    );
    for (int r = 0; r < gridCount; r++) {
      for (int c = 0; c < gridCount; c++) {
        if (isInsideFinderZone(c, r)) continue;
        hash = ((hash * 1103515245) + 12345) & 0x7FFFFFFF;
        if ((hash >> 16) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(
              c * cellSize,
              r * cellSize,
              cellSize + 0.25,
              cellSize + 0.25,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) {
    return oldDelegate.payload != payload;
  }
}
