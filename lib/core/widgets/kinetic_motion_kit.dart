import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Fondo técnico con rejilla sutil y resplandor radial reactivo al scroll.
class KineticGridBackdrop extends StatelessWidget {
  final ScrollController? scrollController;
  final Color accentGlow;
  final Widget child;

  const KineticGridBackdrop({
    super.key,
    this.scrollController,
    this.accentGlow = AppTokens.voltAccent,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTokens.obsidianCanvas,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: scrollController != null
                  ? AnimatedBuilder(
                      animation: scrollController!,
                      builder: (context, _) {
                        final offset = scrollController!.hasClients
                            ? scrollController!.offset
                            : 0.0;
                        return CustomPaint(
                          painter: _KineticGridPainter(
                            scrollOffset: offset,
                            accentGlow: accentGlow,
                          ),
                        );
                      },
                    )
                  : CustomPaint(
                      painter: _KineticGridPainter(
                        scrollOffset: 0.0,
                        accentGlow: accentGlow,
                      ),
                    ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _KineticGridPainter extends CustomPainter {
  final double scrollOffset;
  final Color accentGlow;

  const _KineticGridPainter({
    required this.scrollOffset,
    required this.accentGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double gridSpacing = 34.0;
    final double parallaxY = -(scrollOffset * 0.18) % gridSpacing;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.032)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    for (double y = parallaxY; y <= size.height; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final double glowCenterY = (size.height * 0.18 - (scrollOffset * 0.08))
        .clamp(-size.height * 0.2, size.height * 0.65);
    final glowRect = Rect.fromCircle(
      center: Offset(size.width * 0.5, glowCenterY),
      radius: size.width * 0.85,
    );

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentGlow.withValues(alpha: 0.14),
          accentGlow.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(glowRect);

    canvas.drawRect(Offset.zero & size, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _KineticGridPainter oldDelegate) {
    return oldDelegate.scrollOffset != scrollOffset ||
        oldDelegate.accentGlow != accentGlow;
  }
}

/// Franja infinita sin superposición: mide el ancho real del texto con TextPainter
/// y encadena copias exactas en un Row continuo.
class KineticMarqueeTicker extends StatefulWidget {
  final List<String> items;
  final Color backgroundColor;
  final Color textColor;
  final double height;
  final double velocityPxPerSecond;

  const KineticMarqueeTicker({
    super.key,
    required this.items,
    this.backgroundColor = AppTokens.voltAccent,
    this.textColor = AppTokens.textDark,
    this.height = 34.0,
    this.velocityPxPerSecond = 52.0,
  });

  @override
  State<KineticMarqueeTicker> createState() => _KineticMarqueeTickerState();
}

class _KineticMarqueeTickerState extends State<KineticMarqueeTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  String _cycleText = '';
  double _cycleWidth = 0.0;
  TextStyle? _cachedStyle;
  TextScaler? _lastTextScaler;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recomputeMetrics();
  }

  @override
  void didUpdateWidget(covariant KineticMarqueeTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items ||
        oldWidget.textColor != widget.textColor ||
        oldWidget.velocityPxPerSecond != widget.velocityPxPerSecond) {
      _recomputeMetrics();
    }
  }

  void _recomputeMetrics() {
    final cleanedItems = widget.items
        .map((item) => item.trim().toUpperCase())
        .where((item) => item.isNotEmpty)
        .toList();

    if (cleanedItems.isEmpty) {
      _cycleText = '';
      _cycleWidth = 0.0;
      _controller.stop();
      return;
    }

    final textScaler = MediaQuery.textScalerOf(context);
    final nextCycleText = '${cleanedItems.join('   ///   ')}   ///   ';
    final style = AppTokens.monoTelemetry(
      fontSize: 10.5,
      color: widget.textColor,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.2,
    );

    if (nextCycleText == _cycleText &&
        _lastTextScaler == textScaler &&
        _cachedStyle == style &&
        _cycleWidth > 0) {
      return;
    }

    final painter = TextPainter(
      text: TextSpan(text: nextCycleText, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(minWidth: 0, maxWidth: double.infinity);

    _cycleText = nextCycleText;
    _cachedStyle = style;
    _lastTextScaler = textScaler;
    _cycleWidth = math.max(painter.width.ceilToDouble(), 1.0);

    final speed = widget.velocityPxPerSecond.clamp(15.0, 240.0);
    final durationMs = ((_cycleWidth / speed) * 1000).round().clamp(
      2500,
      60000,
    );

    final currentProgress = _controller.value;
    _controller
      ..stop()
      ..duration = Duration(milliseconds: durationMs)
      ..value = currentProgress
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cycleText.isEmpty || _cycleWidth <= 0) {
      return const SizedBox.shrink();
    }

    final style =
        _cachedStyle ??
        AppTokens.monoTelemetry(
          fontSize: 10.5,
          color: widget.textColor,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        );

    return RepaintBoundary(
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: widget.backgroundColor,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final repeatCount = (viewportWidth / _cycleWidth).ceil() + 2;

            final strip = OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: double.infinity,
              minHeight: widget.height,
              maxHeight: widget.height,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  repeatCount,
                  (_) => SizedBox(
                    width: _cycleWidth,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _cycleText,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: style,
                      ),
                    ),
                  ),
                ),
              ),
            );

            return ClipRect(
              child: AnimatedBuilder(
                animation: _controller,
                child: strip,
                builder: (context, child) {
                  final dx = -(_controller.value * _cycleWidth);
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Tarjeta con revelación 3D sutil controlada por el scroll del viewport.
class ScrollReveal3DCard extends StatelessWidget {
  final ScrollController? scrollController;
  final Widget child;
  final double maxTiltRadians;

  const ScrollReveal3DCard({
    super.key,
    this.scrollController,
    required this.child,
    this.maxTiltRadians = 0.08,
  });

  @override
  Widget build(BuildContext context) {
    final controller = scrollController;
    if (controller == null) return child;

    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, staticChild) {
        double progress = 0.0;
        final renderObject = context.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize) {
          final viewportHeight = MediaQuery.sizeOf(context).height;
          if (viewportHeight > 0) {
            final cardCenterY =
                renderObject.localToGlobal(Offset.zero).dy +
                (renderObject.size.height * 0.5);
            final normalized =
                ((cardCenterY - (viewportHeight * 0.5)) /
                        (viewportHeight * 0.65))
                    .clamp(-1.0, 1.0);
            progress = normalized;
          }
        }

        final tiltX = progress * maxTiltRadians;
        final scale = 1.0 - (progress.abs() * 0.025);
        final translateY = progress * 6.0;

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..translateByDouble(0.0, translateY, 0.0, 1.0)
          ..rotateX(tiltX)
          ..scaleByDouble(scale, scale, 1.0, 1.0);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: staticChild,
        );
      },
    );
  }
}

/// Vitrina interactiva 3D con inclinación táctil y reflejo especular dinámico.
class InteractiveTiltStage extends StatefulWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final double maxTiltRadians;

  const InteractiveTiltStage({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.maxTiltRadians = 0.14,
  });

  @override
  State<InteractiveTiltStage> createState() => _InteractiveTiltStageState();
}

class _InteractiveTiltStageState extends State<InteractiveTiltStage> {
  Offset _normalizedTouch = Offset.zero;
  bool _isInteracting = false;

  void _updateFromLocalPosition(Offset localPosition, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final dx = ((localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final dy = ((localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);
    setState(() {
      _isInteracting = true;
      _normalizedTouch = Offset(dx, dy);
    });
  }

  void _resetTilt() {
    if (!_isInteracting && _normalizedTouch == Offset.zero) return;
    setState(() {
      _isInteracting = false;
      _normalizedTouch = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 300,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 300,
        );

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanDown: (details) =>
              _updateFromLocalPosition(details.localPosition, size),
          onPanUpdate: (details) =>
              _updateFromLocalPosition(details.localPosition, size),
          onPanEnd: (_) => _resetTilt(),
          onPanCancel: _resetTilt,
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(end: _normalizedTouch),
            duration: Duration(milliseconds: _isInteracting ? 90 : 320),
            curve: AppTokens.gsapPower3Out,
            builder: (context, offset, child) {
              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(-offset.dy * widget.maxTiltRadians)
                ..rotateY(offset.dx * widget.maxTiltRadians);

              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: ClipRRect(
                  borderRadius: widget.borderRadius,
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      child!,
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: _isInteracting ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 180),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment(offset.dx, offset.dy),
                                  radius: 0.95,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.16),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Indicador circular pulsante para estados en tiempo real.
class KineticPulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const KineticPulseDot({
    super.key,
    this.color = AppTokens.voltAccent,
    this.size = 8.0,
  });

  @override
  State<KineticPulseDot> createState() => _KineticPulseDotState();
}

class _KineticPulseDotState extends State<KineticPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 2.1,
      height: widget.size * 2.1,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final scale = 0.8 + (_controller.value * 1.3);
          final opacity = (1.0 - _controller.value).clamp(0.0, 1.0);

          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: opacity * 0.45),
                  ),
                ),
              ),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Transición cinematográfica para navegación entre pantallas.
class KineticHeroPageRoute<T> extends PageRouteBuilder<T> {
  KineticHeroPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppTokens.gsapPower3Out,
            reverseCurve: Curves.easeInCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.045),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.965, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
}
