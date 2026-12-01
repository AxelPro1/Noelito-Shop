import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/gsap_glass_kit.dart';
import '../../catalog/presentation/screens/main_shell_screen.dart';
import 'customer_auth_screen.dart';

class _OnboardingSlideData {
  final String tag;
  final String title;
  final String subtitle;
  final String? imageUrl;
  final IconData heroIcon;
  final Color accentColor;
  final List<String> previewChips;

  const _OnboardingSlideData({
    required this.tag,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    required this.heroIcon,
    required this.accentColor,
    required this.previewChips,
  });

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  factory _OnboardingSlideData.fromJson(Map<String, dynamic> map, int index) {
    final rawImage = (map['image_url'] ?? '').toString().trim();
    final rawChips = map['chips'];
    final chips = <String>[];
    if (rawChips is List) {
      for (final item in rawChips) {
        final text = item.toString().trim();
        if (text.isNotEmpty) chips.add(text);
      }
    }

    const fallbackIcons = [
      Icons.bolt_rounded,
      Icons.local_offer_rounded,
      Icons.qr_code_2_rounded,
    ];

    return _OnboardingSlideData(
      tag: (map['tag'] ?? 'NOELITO SHOP // BOLIVIA').toString(),
      title: (map['title'] ?? 'Noelito Shop').toString(),
      subtitle: (map['description'] ?? '').toString(),
      imageUrl: rawImage.isEmpty ? null : rawImage,
      heroIcon: fallbackIcons[index % fallbackIcons.length],
      accentColor: _parseHexColor(
        map['accent_hex']?.toString(),
        AppTokens.voltAccent,
      ),
      previewChips: chips,
    );
  }

  static Color _parseHexColor(String? rawHex, Color fallback) {
    if (rawHex == null || rawHex.trim().isEmpty) return fallback;
    final cleaned = rawHex.trim().replaceFirst('#', '');
    final normalized = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final parsed = int.tryParse(normalized, radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }
}

class WelcomeEntryScreen extends StatefulWidget {
  const WelcomeEntryScreen({super.key});

  @override
  State<WelcomeEntryScreen> createState() => _WelcomeEntryScreenState();
}

class _WelcomeEntryScreenState extends State<WelcomeEntryScreen>
    with TickerProviderStateMixin {
  static const String _splashAssetPath = 'assets/images/noelito_splash.jpg';
  static const Color _splashBg = Color(0xFF060E17);
  static const Color _brandCyan = Color(0xFF00D4FF);
  static const Color _brandOrange = Color(0xFFFF8A00);

  static const List<_OnboardingSlideData> _defaultSlides = [
    _OnboardingSlideData(
      tag: 'SUCURSAL COCHABAMBA // ENVÍOS NACIONALES',
      title: 'Explora tenis y streetwear',
      subtitle: 'Stock real desde nuestra sucursal en Cochabamba con envíos seguros a los 9 departamentos de Bolivia.',
      heroIcon: Icons.bolt_rounded,
      accentColor: AppTokens.voltAccent,
      previewChips: ['Sucursal CBBA', '9 Departamentos', 'Envío 24H'],
    ),
    _OnboardingSlideData(
      tag: 'PRECIOS POR CURVA',
      title: 'Descuentos mayoristas al instante',
      subtitle: 'Arma tu pedido desde 3 o 6 unidades y desbloquea tarifas preferenciales automáticamente.',
      heroIcon: Icons.local_offer_rounded,
      accentColor: AppTokens.alibabaAccent,
      previewChips: ['Detalle 1+', 'Lote 3+ uds', 'Mayorista 6+'],
    ),
    _OnboardingSlideData(
      tag: 'PAGO QR SIMPLE INTERBANCARIO',
      title: 'Compra segura y verificada',
      subtitle: 'Paga con QR desde cualquier banco de Bolivia, sube tu comprobante y coordina tu envío por WhatsApp.',
      heroIcon: Icons.qr_code_2_rounded,
      accentColor: AppTokens.savingsEmerald,
      previewChips: ['QR Simple BOB', 'Comprobante', 'Estado en vivo'],
    ),
  ];

  late final AnimationController _splashController;
  late final AnimationController _ambientController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _progressFill;
  late final Animation<double> _shimmerSweep;
  late final Animation<double> _ambientOpacity;

  final PageController _pageController = PageController();
  ImageProvider? _splashImageProvider;
  RealtimeChannel? _onboardingChannel;
  List<_OnboardingSlideData> _slides = _defaultSlides;
  Timer? _autoSlideTimer;
  int _currentSlide = 0;
  bool _introStarted = false;
  bool _isImageReady = false;
  bool _showOnboarding = false;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4600),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _ambientOpacity = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );

    _logoFade = CurvedAnimation(
      parent: _splashController,
      curve: const Interval(0.0, 0.18, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.0, 0.34, curve: Curves.easeOutCubic),
      ),
    );

    _shimmerSweep = Tween<double>(begin: -1.4, end: 1.6).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.24, 0.72, curve: Curves.easeInOutCubic),
      ),
    );

    _progressFill = CurvedAnimation(
      parent: _splashController,
      curve: const Interval(0.08, 0.96, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_introStarted) {
      _introStarted = true;
      final size = MediaQuery.sizeOf(context);
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final targetWidth = (size.width * dpr).round().clamp(480, 1080);

      _splashImageProvider = ResizeImage(
        const AssetImage(_splashAssetPath),
        width: targetWidth,
      );

      unawaited(_precacheAndRunIntro());
    }
  }

  Future<void> _fetchOnboardingSlides() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final response = await Supabase.instance.client
          .from('onboarding_slides')
          .select(
            'id, tag, title, description, image_url, chips, accent_hex, sort_order, is_active',
          )
          .eq('is_active', true)
          .order('sort_order', ascending: true)
          .order('created_at', ascending: true);

      final parsed = <_OnboardingSlideData>[];
      for (int i = 0; i < response.length; i++) {
        parsed.add(_OnboardingSlideData.fromJson(response[i], i));
      }

      if (!mounted || parsed.isEmpty) return;
      setState(() {
        _slides = parsed;
        if (_currentSlide >= _slides.length) {
          _currentSlide = 0;
        }
      });
    } catch (error) {
      debugPrint('[NOELITO ONBOARDING] Usando slides locales: $error');
    }
  }

  void _subscribeOnboardingRealtime() {
    if (!SupabaseConfig.isConfigured) return;
    _unsubscribeOnboardingRealtime();

    _onboardingChannel = Supabase.instance.client
        .channel('onboarding-slides-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'onboarding_slides',
          callback: (_) {
            unawaited(_fetchOnboardingSlides());
          },
        )
        .subscribe();
  }

  void _unsubscribeOnboardingRealtime() {
    if (_onboardingChannel != null && SupabaseConfig.isConfigured) {
      unawaited(Supabase.instance.client.removeChannel(_onboardingChannel!));
      _onboardingChannel = null;
    }
  }

  Future<void> _precacheAndRunIntro() async {
    // Descargamos los slides en paralelo mientras precargamos el preview
    unawaited(_fetchOnboardingSlides());

    final provider = _splashImageProvider;
    if (provider != null) {
      try {
        await precacheImage(
          provider,
          context,
        ).timeout(const Duration(milliseconds: 1500));
      } catch (error) {
        debugPrint('[NOELITO SPLASH] Error precargando preview: $error');
      }
    }

    if (!mounted) return;
    setState(() => _isImageReady = true);

    _ambientController.repeat(reverse: true);
    await _splashController.forward();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    _ambientController.stop();

    final alreadySignedIn =
        SupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null;

    if (alreadySignedIn) {
      _goToStore();
      return;
    }

    _subscribeOnboardingRealtime();
    setState(() => _showOnboarding = true);
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients || _slides.length <= 1) {
        return;
      }
      final next = (_currentSlide + 1) % _slides.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _unsubscribeOnboardingRealtime();
    _splashController.dispose();
    _ambientController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _goToStore() {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    _autoSlideTimer?.cancel();
    _unsubscribeOnboardingRealtime();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const MainShellScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
  }

  Future<void> _handleSignInTap() async {
    HapticFeedback.mediumImpact();
    final authenticated = await CustomerAuthScreen.requireAuth(
      context,
      initialRegisterMode: false,
    );
    if (!mounted) return;
    if (authenticated) {
      _goToStore();
    }
  }

  void _handleGuestTap() {
    HapticFeedback.selectionClick();
    _goToStore();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _showOnboarding ? AppTokens.obsidianCanvas : _splashBg,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 520),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _showOnboarding
            ? _buildOnboardingView(context)
            : _buildSplashIntroView(context),
      ),
    );
  }

  Widget _buildSplashIntroView(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final ImageProvider imageProvider =
        _splashImageProvider ?? const AssetImage(_splashAssetPath);

    return ColoredBox(
      key: const ValueKey('splash_intro'),
      color: _splashBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: FadeTransition(
              opacity: _ambientOpacity,
              child: const Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(-0.55, -0.08),
                        radius: 0.9,
                        colors: [Color(0x3000D4FF), Colors.transparent],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.55, -0.05),
                        radius: 0.9,
                        colors: [Color(0x30FF8A00), Colors.transparent],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isImageReady)
            RepaintBoundary(
              child: FadeTransition(
                opacity: _logoFade,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: Image(
                    image: imageProvider,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Agrega la imagen en:\n$_splashAssetPath',
                            textAlign: TextAlign.center,
                            style: AppTokens.monoTelemetry(
                              fontSize: 12,
                              color: _brandCyan,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          if (_isImageReady)
            IgnorePointer(
              child: RepaintBoundary(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _shimmerSweep,
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        width: 110,
                        height: screenSize.height * 1.2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.10),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    builder: (context, child) {
                      final dx = _shimmerSweep.value * screenSize.width;
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: screenSize.height * 0.27,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, _splashBg, _splashBg],
                    stops: [0.0, 0.36, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(36, 0, 36, 48),
                child: RepaintBoundary(
                  child: FadeTransition(
                    opacity: _logoFade,
                    child: AnimatedBuilder(
                      animation: _progressFill,
                      builder: (context, _) {
                        final double progress = _progressFill.value.clamp(
                          0.0,
                          1.0,
                        );
                        final int percent = (progress * 100).round();

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'COCHABAMBA • ENVÍOS A TODA BOLIVIA',
                              textAlign: TextAlign.center,
                              style: AppTokens.monoTelemetry(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.72),
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              height: 16,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A1421),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Color.lerp(
                                    _brandCyan,
                                    _brandOrange,
                                    progress,
                                  )!.withValues(alpha: 0.55),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _brandCyan.withValues(alpha: 0.20),
                                    blurRadius: 14,
                                    offset: const Offset(-4, 0),
                                  ),
                                  BoxShadow(
                                    color: _brandOrange.withValues(alpha: 0.18),
                                    blurRadius: 14,
                                    offset: const Offset(4, 0),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: math.max(0.06, progress),
                                    heightFactor: 1.0,
                                    child: const DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.all(
                                          Radius.circular(999),
                                        ),
                                        gradient: LinearGradient(
                                          colors: [
                                            _brandCyan,
                                            Color(0xFF47E1B8),
                                            _brandOrange,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'CARGANDO CATÁLOGO... $percent%',
                              style: AppTokens.monoTelemetry(
                                fontSize: 9.5,
                                color: _brandCyan,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnboardingView(BuildContext context) {
    final safeIndex = _slides.isEmpty
        ? 0
        : _currentSlide.clamp(0, _slides.length - 1);
    final activeSlide = _slides[safeIndex];

    return SafeArea(
      key: const ValueKey('onboarding_gate'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppTokens.voltAccent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: AppTokens.textDark,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'NOELITO SHOP',
                  style: AppTokens.monoTelemetry(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentSlide = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return _buildSlideCard(slide);
                },
              ),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Column(
                key: ValueKey('${safeIndex}_${activeSlide.title}'),
                children: [
                  Text(
                    activeSlide.title,
                    textAlign: TextAlign.center,
                    style: AppTokens.editorialSerif(fontSize: 25),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    activeSlide.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTokens.textMuted,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (index) {
                final isActive = index == safeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isActive ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppTokens.voltAccent
                        : AppTokens.elevatedSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            GsapPressable(
              onTap: _handleSignInTap,
              child: Container(
                width: double.infinity,
                height: 54,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppTokens.voltAccent,
                  borderRadius: AppTokens.radiusPill,
                ),
                child: const Text(
                  'INICIAR SESIÓN',
                  style: TextStyle(
                    color: AppTokens.textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GsapPressable(
              onTap: _handleGuestTap,
              child: Container(
                width: double.infinity,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTokens.cardSurface,
                  borderRadius: AppTokens.radiusPill,
                  border: Border.all(color: AppTokens.borderBright),
                ),
                child: const Text(
                  'CONTINUAR COMO INVITADO',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlideCard(_OnboardingSlideData slide) {
    if (slide.hasImage) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(28),
          glowColor: slide.accentColor,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  slide.imageUrl!,
                  fit: BoxFit.cover,
                  cacheWidth: 900,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: slide.accentColor,
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => _buildIconFallbackContent(slide),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.48, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: 0.14),
                        const Color(0xE808090C),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: AppTokens.radiusPill,
                          border: Border.all(
                            color: slide.accentColor.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Text(
                          slide.tag.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: AppTokens.monoTelemetry(
                            fontSize: 9.5,
                            color: slide.accentColor,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (slide.previewChips.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: slide.previewChips.map((chip) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.obsidianCanvas.withValues(
                                  alpha: 0.82,
                                ),
                                borderRadius: AppTokens.radiusPill,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              child: Text(
                                chip,
                                style: AppTokens.monoTelemetry(
                                  fontSize: 10,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(28),
        glowColor: slide.accentColor,
        padding: const EdgeInsets.all(22),
        child: _buildIconFallbackContent(slide),
      ),
    );
  }

  Widget _buildIconFallbackContent(_OnboardingSlideData slide) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: slide.accentColor.withValues(alpha: 0.14),
            borderRadius: AppTokens.radiusPill,
            border: Border.all(
              color: slide.accentColor.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            slide.tag.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTokens.monoTelemetry(
              fontSize: 9.5,
              color: slide.accentColor,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: 124,
          height: 124,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: slide.accentColor.withValues(alpha: 0.14),
            border: Border.all(
              color: slide.accentColor.withValues(alpha: 0.65),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: slide.accentColor.withValues(alpha: 0.22),
                blurRadius: 30,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(slide.heroIcon, size: 56, color: slide.accentColor),
        ),
        if (slide.previewChips.isNotEmpty) ...[
          const SizedBox(height: 26),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: slide.previewChips.map((chip) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTokens.obsidianCanvas,
                  borderRadius: AppTokens.radiusPill,
                  border: Border.all(color: AppTokens.borderSubtle),
                ),
                child: Text(
                  chip,
                  style: AppTokens.monoTelemetry(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
