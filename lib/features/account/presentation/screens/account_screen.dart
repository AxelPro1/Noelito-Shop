// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gsap_glass_kit.dart';
import '../../../../core/widgets/kinetic_motion_kit.dart';
import '../../../auth/domain/auth_controller.dart';
import '../../../auth/presentation/customer_auth_screen.dart';
import '../../../catalog/domain/models/apparel_models.dart';

class _CustomerOrderSummary {
  final String id;
  final String orderCode;
  final String status;
  final double totalBob;
  final int totalUnits;
  final String shippingDepartment;
  final String? receiptUrl;
  final String? adminNote;

  const _CustomerOrderSummary({
    required this.id,
    required this.orderCode,
    required this.status,
    required this.totalBob,
    required this.totalUnits,
    required this.shippingDepartment,
    required this.receiptUrl,
    required this.adminNote,
  });

  bool get hasReceipt => receiptUrl != null && receiptUrl!.isNotEmpty;
  bool get hasAdminNote => adminNote != null && adminNote!.isNotEmpty;
  bool get isObserved => status == 'observed';

  factory _CustomerOrderSummary.fromJson(Map<String, dynamic> map) {
    final rawUrl = (map['payment_receipt_url'] ?? '').toString().trim();
    final rawNote = (map['admin_note'] ?? '').toString().trim();
    final rawDept = (map['shipping_department'] ?? '').toString().trim();
    return _CustomerOrderSummary(
      id: (map['id'] ?? '').toString(),
      orderCode: (map['order_code'] ?? '').toString(),
      status: (map['status'] ?? 'pending_verification').toString(),
      totalBob: (map['total_bob'] as num?)?.toDouble() ?? 0.0,
      totalUnits: (map['total_units'] as num?)?.toInt() ?? 0,
      shippingDepartment: rawDept.isNotEmpty ? rawDept : 'Cochabamba',
      receiptUrl: rawUrl.isEmpty ? null : rawUrl,
      adminNote: rawNote.isEmpty ? null : rawNote,
    );
  }
}

class AccountScreen extends StatefulWidget {
  final BoliviaCity selectedCity;
  final ValueChanged<BoliviaCity> onCityChanged;

  const AccountScreen({
    super.key,
    required this.selectedCity,
    required this.onCityChanged,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  static const List<String> _nationalCoverage = [
    'Cochabamba',
    'Santa Cruz',
    'La Paz',
    'Oruro',
    'Potosí',
    'Chuquisaca',
    'Tarija',
    'Beni',
    'Pando',
  ];

  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();
  late final AuthController _authController;

  List<_CustomerOrderSummary> _orders = const [];
  bool _isLoadingOrders = false;
  String? _resubmittingOrderId;
  RealtimeChannel? _ordersChannel;
  String? _subscribedUserId;

  @override
  void initState() {
    super.initState();
    _ensureCochabambaStockSelected();
    _authController = AuthController()..initialize();
    _authController.addListener(_onAuthChanged);
    _syncOrdersWithAuthState();
  }

  void _ensureCochabambaStockSelected() {
    for (final city in BoliviaCity.values) {
      if (city.code.toUpperCase() == 'CBBA' && city != widget.selectedCity) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onCityChanged(city);
        });
        break;
      }
    }
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    _unsubscribeOrders();
    _authController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    _syncOrdersWithAuthState();
  }

  void _syncOrdersWithAuthState() {
    if (!SupabaseConfig.isConfigured) return;
    final userId = _authController.user?.id;

    if (userId == null) {
      _unsubscribeOrders();
      if (_orders.isNotEmpty && mounted) {
        setState(() => _orders = const []);
      }
      return;
    }

    if (_subscribedUserId != userId) {
      _subscribedUserId = userId;
      unawaited(_fetchMyOrders(userId));
      _subscribeMyOrdersRealtime(userId);
    }
  }

  Future<void> _fetchMyOrders(String userId) async {
    if (!mounted) return;
    setState(() => _isLoadingOrders = true);

    try {
      final response = await Supabase.instance.client
          .from('orders')
          .select(
            'id, order_code, status, total_bob, total_units, shipping_department, payment_receipt_url, admin_note, created_at',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(20);

      final parsedOrders = <_CustomerOrderSummary>[];
      for (final row in response) {
        parsedOrders.add(_CustomerOrderSummary.fromJson(row));
      }

      if (!mounted) return;
      setState(() {
        _orders = parsedOrders;
      });
    } catch (error) {
      debugPrint('[NOELITO ACCOUNT] Error cargando órdenes: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoadingOrders = false);
      }
    }
  }

  void _subscribeMyOrdersRealtime(String userId) {
    _unsubscribeOrders();
    final client = Supabase.instance.client;

    _ordersChannel = client
        .channel('customer-orders-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) {
            unawaited(_fetchMyOrders(userId));
          },
        )
        .subscribe();
  }

  void _unsubscribeOrders() {
    _subscribedUserId = null;
    if (_ordersChannel != null && SupabaseConfig.isConfigured) {
      unawaited(Supabase.instance.client.removeChannel(_ordersChannel!));
      _ordersChannel = null;
    }
  }

  Future<void> _openAuth({required bool registerMode}) async {
    HapticFeedback.mediumImpact();
    await CustomerAuthScreen.requireAuth(
      context,
      initialRegisterMode: registerMode,
    );
  }

  Future<void> _handleSignOut() async {
    HapticFeedback.mediumImpact();
    await _authController.signOut();
  }

  Future<bool> _resubmitReceiptForOrder(_CustomerOrderSummary order) async {
    if (!SupabaseConfig.isConfigured) return false;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return false;

    HapticFeedback.mediumImpact();
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) return false;

      if (!mounted) return false;
      setState(() => _resubmittingOrderId = order.id);

      final bytes = await picked.readAsBytes();
      final rawName = picked.name;
      final ext = rawName.contains('.')
          ? rawName.split('.').last.toLowerCase()
          : 'jpg';
      final storagePath =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await client.storage
          .from('payment-receipts')
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
              upsert: false,
            ),
          );

      final publicUrl = client.storage
          .from('payment-receipts')
          .getPublicUrl(storagePath);

      await client
          .from('orders')
          .update({
            'payment_receipt_url': publicUrl,
            'status': 'pending_verification',
            'admin_note': null,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', order.id)
          .eq('user_id', user.id);

      await _fetchMyOrders(user.id);

      if (mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTokens.cardSurface,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Nuevo comprobante enviado para ${order.orderCode}. Estado: Pendiente a verificar pago.',
              style: const TextStyle(
                color: AppTokens.voltAccent,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        );
      }
      return true;
    } catch (error) {
      debugPrint('[NOELITO ACCOUNT] Error resubiendo comprobante: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTokens.primaryCrimson,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'No se pudo subir el nuevo comprobante. Intenta nuevamente.',
              style: TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _resubmittingOrderId = null);
      }
    }
  }

  ({String label, Color color, IconData icon}) _statusBadge(String rawStatus) {
    switch (rawStatus) {
      case 'paid':
      case 'shipped':
      case 'delivered':
        return (
          label: 'PAGO VERIFICADO',
          color: AppTokens.savingsEmerald,
          icon: Icons.verified_rounded,
        );
      case 'observed':
        return (
          label: 'PEDIDO OBSERVADO',
          color: AppTokens.alibabaAccent,
          icon: Icons.warning_amber_rounded,
        );
      case 'rejected':
        return (
          label: 'PAGO RECHAZADO',
          color: AppTokens.primaryCrimson,
          icon: Icons.cancel_rounded,
        );
      case 'cancelled':
        return (
          label: 'CANCELADO',
          color: AppTokens.primaryCrimson,
          icon: Icons.cancel_outlined,
        );
      case 'pending_verification':
      default:
        return (
          label: 'PENDIENTE A VERIFICAR PAGO',
          color: AppTokens.voltAccent,
          icon: Icons.hourglass_top_rounded,
        );
    }
  }

  void _showOrderReceiptModal(_CustomerOrderSummary order) {
    HapticFeedback.selectionClick();
    final badge = _statusBadge(order.status);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool isUploadingHere = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
              ),
              decoration: const BoxDecoration(
                color: AppTokens.obsidianCanvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: AppTokens.borderBright)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.paddingOf(sheetContext).bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COMPROBANTE QR // ${order.orderCode}',
                              style: AppTokens.monoTelemetry(
                                fontSize: 10,
                                color: AppTokens.voltAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Bs. ${order.totalBob.toStringAsFixed(0)} • Envío a ${order.shippingDepartment}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                              ),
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
                        onTap: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Estado actual del pago
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: badge.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: badge.color.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(badge.icon, size: 16, color: badge.color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            badge.label,
                            style: AppTokens.monoTelemetry(
                              fontSize: 10.5,
                              color: badge.color,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Comentario del administrador (si fue observado o rechazado)
                  if (order.hasAdminNote) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: badge.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: badge.color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MENSAJE DE NOELITO SHOP',
                            style: AppTokens.monoTelemetry(
                              fontSize: 9.5,
                              color: badge.color,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.adminNote!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Botón para resubir comprobante cuando está observado
                  if (order.isObserved) ...[
                    const SizedBox(height: 12),
                    GsapPressable(
                      onTap: isUploadingHere
                          ? null
                          : () async {
                              setModalState(() => isUploadingHere = true);
                              final ok = await _resubmitReceiptForOrder(order);
                              if (!sheetContext.mounted) return;
                              if (ok) {
                                Navigator.of(sheetContext).pop();
                              } else {
                                setModalState(() => isUploadingHere = false);
                              }
                            },
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppTokens.voltAccent,
                          borderRadius: AppTokens.radiusPill,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isUploadingHere)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppTokens.textDark,
                                ),
                              )
                            else
                              const Icon(
                                Icons.upload_file_rounded,
                                color: AppTokens.textDark,
                                size: 18,
                              ),
                            const SizedBox(width: 8),
                            Text(
                              isUploadingHere
                                  ? 'SUBIENDO NUEVO COMPROBANTE...'
                                  : 'SUBIR NUEVO COMPROBANTE',
                              style: const TextStyle(
                                color: AppTokens.textDark,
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
                  const SizedBox(height: 16),

                  // Foto del comprobante con zoom táctil
                  if (order.hasReceipt)
                    Flexible(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          color: AppTokens.cardSurface,
                          child: InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 4.0,
                            child: Image.network(
                              order.receiptUrl!,
                              fit: BoxFit.contain,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const SizedBox(
                                      height: 240,
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: AppTokens.voltAccent,
                                        ),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stackTrace) {
                                return const SizedBox(
                                  height: 190,
                                  child: Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Text(
                                        'No se pudo cargar la imagen del comprobante.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppTokens.textMuted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 160,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTokens.cardSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTokens.borderSubtle),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.image_not_supported_outlined,
                            color: AppTokens.textMuted,
                            size: 32,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Esta orden no tiene foto de comprobante adjunta.',
                            style: TextStyle(
                              color: AppTokens.textMuted,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (order.hasReceipt) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Pellizca la imagen para hacer zoom.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTokens.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _authController,
      builder: (context, _) {
        final isAuthenticated = _authController.isAuthenticated;
        final isLoading = _authController.isLoading;
        final userEmail = _authController.user?.email ?? '';
        final displayName =
            (_authController.profile?.fullName.isNotEmpty ?? false)
            ? _authController.profile!.fullName
            : (userEmail.isNotEmpty ? userEmail.split('@').first : 'Cliente');

        return KineticGridBackdrop(
          scrollController: _scrollController,
          accentGlow: isAuthenticated
              ? AppTokens.savingsEmerald
              : AppTokens.voltAccent,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  MediaQuery.paddingOf(context).top + 14,
                  18,
                  124,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                KineticPulseDot(
                                  color: isAuthenticated
                                      ? AppTokens.savingsEmerald
                                      : AppTokens.voltAccent,
                                  size: 6.5,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isAuthenticated
                                      ? 'SESIÓN ACTIVA // GMAIL'
                                      : 'INVITADO // REGISTRO REQUERIDO',
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 10,
                                    color: isAuthenticated
                                        ? AppTokens.savingsEmerald
                                        : AppTokens.voltAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'MI CUENTA',
                              style: AppTokens.editorialSerif(fontSize: 30),
                            ),
                          ],
                        ),
                        EditorialCircleButton(
                          icon: isAuthenticated
                              ? Icons.verified_user_rounded
                              : Icons.person_add_alt_1_rounded,
                          backgroundColor: isAuthenticated
                              ? AppTokens.voltAccent
                              : AppTokens.elevatedSurface,
                          iconColor: isAuthenticated
                              ? AppTokens.textDark
                              : Colors.white,
                          onTap: () {
                            if (isAuthenticated) {
                              unawaited(_handleSignOut());
                            } else {
                              unawaited(_openAuth(registerMode: true));
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Tarjeta Credencial Google / Supabase Auth
                    GlassSurface(
                      padding: const EdgeInsets.all(20),
                      glowColor: isAuthenticated
                          ? AppTokens.savingsEmerald
                          : AppTokens.voltAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color:
                                      (isAuthenticated
                                              ? AppTokens.savingsEmerald
                                              : AppTokens.voltAccent)
                                          .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isAuthenticated
                                        ? AppTokens.savingsEmerald
                                        : AppTokens.voltAccent,
                                  ),
                                ),
                                child: Icon(
                                  isAuthenticated
                                      ? Icons.verified_rounded
                                      : Icons.lock_person_rounded,
                                  color: isAuthenticated
                                      ? AppTokens.savingsEmerald
                                      : AppTokens.voltAccent,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAuthenticated
                                          ? 'CUENTA VERIFICADA'
                                          : 'REGISTRO OBLIGATORIO',
                                      style: AppTokens.monoTelemetry(
                                        fontSize: 9.5,
                                        color: isAuthenticated
                                            ? AppTokens.savingsEmerald
                                            : AppTokens.voltAccent,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isAuthenticated
                                          ? displayName
                                          : 'Crea tu cuenta primero',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTokens.editorialSerif(
                                        fontSize: 20,
                                      ),
                                    ),
                                    if (isAuthenticated &&
                                        userEmail.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        userEmail,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTokens.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isAuthenticated
                                ? 'Ya puedes subir comprobantes QR y ver en tiempo real cuando tu pago sea verificado, observado o rechazado.'
                                : 'Si aún no tienes cuenta, debes registrarte primero antes de poder iniciar sesión, subir comprobantes o registrar pagos QR.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTokens.textMuted,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (isAuthenticated)
                            GsapPressable(
                              onTap: isLoading ? null : _handleSignOut,
                              child: Container(
                                width: double.infinity,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppTokens.elevatedSurface,
                                  borderRadius: AppTokens.radiusPill,
                                  border: Border.all(
                                    color: AppTokens.borderBright,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.logout_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'CERRAR SESIÓN',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12.5,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Column(
                              children: [
                                GsapPressable(
                                  onTap: isLoading
                                      ? null
                                      : () => _openAuth(registerMode: true),
                                  child: Container(
                                    width: double.infinity,
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: AppTokens.voltAccent,
                                      borderRadius: AppTokens.radiusPill,
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.person_add_alt_1_rounded,
                                          color: AppTokens.textDark,
                                          size: 19,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'REGISTRARME PRIMERO',
                                          style: TextStyle(
                                            color: AppTokens.textDark,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12.5,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GsapPressable(
                                  onTap: isLoading
                                      ? null
                                      : () => _openAuth(registerMode: false),
                                  child: Container(
                                    width: double.infinity,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppTokens.elevatedSurface,
                                      borderRadius: AppTokens.radiusPill,
                                      border: Border.all(
                                        color: AppTokens.borderBright,
                                      ),
                                    ),
                                    child: const Text(
                                      'YA TENGO CUENTA • INICIAR SESIÓN',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Historial de Compras y Estados de Pago en Tiempo Real
                    if (isAuthenticated) ...[
                      GlassSurface(
                        padding: const EdgeInsets.all(18),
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
                                      'ESTADO EN TIEMPO REAL',
                                      style: AppTokens.monoTelemetry(
                                        fontSize: 9.5,
                                        color: AppTokens.voltAccent,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Mis Pagos QR',
                                      style: AppTokens.editorialSerif(
                                        fontSize: 20,
                                      ),
                                    ),
                                  ],
                                ),
                                GsapPressable(
                                  onTap: () {
                                    final uid = _authController.user?.id;
                                    if (uid != null) {
                                      unawaited(_fetchMyOrders(uid));
                                    }
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.refresh_rounded,
                                      color: AppTokens.voltAccent,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (_isLoadingOrders)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppTokens.voltAccent,
                                  ),
                                ),
                              )
                            else if (_orders.isEmpty)
                              const Text(
                                'Aún no registraste compras con esta cuenta.',
                                style: TextStyle(
                                  color: AppTokens.textMuted,
                                  fontSize: 12.5,
                                ),
                              )
                            else
                              Column(
                                children: _orders.map((order) {
                                  final badge = _statusBadge(order.status);
                                  final isResubmittingThis =
                                      _resubmittingOrderId == order.id;

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: GsapPressable(
                                      onTap: () =>
                                          _showOrderReceiptModal(order),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppTokens.obsidianCanvas,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: badge.color.withValues(
                                              alpha: 0.4,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  order.orderCode,
                                                  style:
                                                      AppTokens.monoTelemetry(
                                                        fontSize: 11,
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                ),
                                                Text(
                                                  'Bs. ${order.totalBob.toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                    color: AppTokens.voltAccent,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(
                                                  badge.icon,
                                                  size: 14,
                                                  color: badge.color,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    badge.label,
                                                    style:
                                                        AppTokens.monoTelemetry(
                                                          fontSize: 10,
                                                          color: badge.color,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (order.hasAdminNote) ...[
                                              const SizedBox(height: 8),
                                              Container(
                                                width: double.infinity,
                                                padding: const EdgeInsets.all(
                                                  9,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: badge.color.withValues(
                                                    alpha: 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: badge.color
                                                        .withValues(
                                                          alpha: 0.35,
                                                        ),
                                                  ),
                                                ),
                                                child: Text(
                                                  'Motivo: ${order.adminNote!}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11.5,
                                                    height: 1.35,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            if (order.isObserved) ...[
                                              const SizedBox(height: 10),
                                              GsapPressable(
                                                onTap: isResubmittingThis
                                                    ? null
                                                    : () => unawaited(
                                                        _resubmitReceiptForOrder(
                                                          order,
                                                        ),
                                                      ),
                                                child: Container(
                                                  width: double.infinity,
                                                  height: 38,
                                                  alignment: Alignment.center,
                                                  decoration:
                                                      const BoxDecoration(
                                                        color: AppTokens
                                                            .voltAccent,
                                                        borderRadius: AppTokens
                                                            .radiusPill,
                                                      ),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      if (isResubmittingThis)
                                                        const SizedBox(
                                                          width: 14,
                                                          height: 14,
                                                          child:
                                                              CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                color: AppTokens
                                                                    .textDark,
                                                              ),
                                                        )
                                                      else
                                                        const Icon(
                                                          Icons
                                                              .upload_file_rounded,
                                                          size: 15,
                                                          color: AppTokens
                                                              .textDark,
                                                        ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        isResubmittingThis
                                                            ? 'SUBIENDO...'
                                                            : 'SUBIR NUEVO COMPROBANTE',
                                                        style: const TextStyle(
                                                          color: AppTokens
                                                              .textDark,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          letterSpacing: 0.4,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${order.totalUnits} uds • Envío a ${order.shippingDepartment}',
                                                    style: const TextStyle(
                                                      color:
                                                          AppTokens.textMuted,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ),
                                                if (order.hasReceipt)
                                                  const Row(
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .receipt_long_rounded,
                                                        size: 13,
                                                        color: AppTokens
                                                            .voltAccent,
                                                      ),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Ver foto',
                                                        style: TextStyle(
                                                          color: AppTokens
                                                              .voltAccent,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Tarjetas de Beneficios
                    Row(
                      children: [
                        Expanded(
                          child: GlassSurface(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NIVEL MAYORISTA',
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 9.5,
                                    color: AppTokens.alibabaAccent,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'PRO GOLD',
                                  style: AppTokens.editorialSerif(fontSize: 20),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Hasta -25% desde 6 uds',
                                  style: TextStyle(
                                    color: AppTokens.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassSurface(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ENVÍO NACIONAL',
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 9.5,
                                    color: AppTokens.savingsEmerald,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'BOLIVIA',
                                  style: AppTokens.editorialSerif(fontSize: 20),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Despacho a los 9 deptos',
                                  style: TextStyle(
                                    color: AppTokens.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tarjeta Sucursal Única Cochabamba + Cobertura Nacional
                    ScrollReveal3DCard(
                      scrollController: _scrollController,
                      child: GlassSurface(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.storefront_rounded,
                                  color: AppTokens.voltAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SUCURSAL ÚNICA // COBERTURA NACIONAL',
                                  style: AppTokens.monoTelemetry(
                                    fontSize: 10,
                                    color: AppTokens.voltAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Cochabamba, Bolivia',
                              style: AppTokens.editorialSerif(fontSize: 21),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Todo nuestro stock se despacha desde nuestra tienda en Cochabamba hacia los 9 departamentos. Elige tu departamento de envío directamente en Tu Bolsa.',
                              style: TextStyle(
                                color: AppTokens.textMuted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _nationalCoverage.map((dept) {
                                final isHq = dept == 'Cochabamba';
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isHq
                                        ? AppTokens.voltAccent
                                        : AppTokens.obsidianCanvas,
                                    borderRadius: AppTokens.radiusPill,
                                    border: Border.all(
                                      color: isHq
                                          ? AppTokens.voltAccent
                                          : AppTokens.borderSubtle,
                                    ),
                                  ),
                                  child: Text(
                                    isHq ? '★ $dept (Sede)' : dept,
                                    style: TextStyle(
                                      color: isHq
                                          ? AppTokens.textDark
                                          : AppTokens.textPrimary,
                                      fontSize: 10.5,
                                      fontWeight: isHq
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
