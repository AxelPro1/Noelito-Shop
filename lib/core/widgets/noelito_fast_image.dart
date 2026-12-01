// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../utils/local_image_store.dart';

class NoelitoFastImage extends StatefulWidget {
  final String? imageUrl;
  final List<String>? galleryUrls;
  final Duration? autoPlayInterval;
  final bool showIndicators;
  final bool showSideArrows;
  final IconData fallbackIcon;
  final double iconSize;
  final int targetCacheWidthPx;
  final BoxFit fit;
  final BorderRadius borderRadius;

  const NoelitoFastImage({
    super.key,
    this.imageUrl,
    this.galleryUrls,
    this.autoPlayInterval,
    this.showIndicators = false,
    this.showSideArrows = false,
    required this.fallbackIcon,
    this.iconSize = 54.0,
    this.targetCacheWidthPx = 500,
    this.fit = BoxFit.cover,
    this.borderRadius = AppTokens.radiusInner,
  });

  @override
  State<NoelitoFastImage> createState() => _NoelitoFastImageState();
}

class _NoelitoFastImageState extends State<NoelitoFastImage> {
  Timer? _carouselTimer;
  int _currentIndex = 0;

  List<String> get _resolvedUrls {
    if (widget.galleryUrls != null && widget.galleryUrls!.isNotEmpty) {
      return widget.galleryUrls!;
    }
    final single = widget.imageUrl?.trim();
    if (single != null && single.isNotEmpty) {
      return [single];
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    _startAutoPlayIfNeeded();
  }

  @override
  void didUpdateWidget(covariant NoelitoFastImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoPlayInterval != widget.autoPlayInterval ||
        oldWidget.galleryUrls?.length != widget.galleryUrls?.length ||
        oldWidget.imageUrl != widget.imageUrl) {
      _carouselTimer?.cancel();
      _currentIndex = 0;
      _startAutoPlayIfNeeded();
    }
  }

  void _startAutoPlayIfNeeded() {
    final urls = _resolvedUrls;
    final interval = widget.autoPlayInterval;
    if (urls.length <= 1 || interval == null) return;

    _carouselTimer = Timer.periodic(interval, (_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = (_currentIndex + 1) % urls.length;
      });
    });
  }

  void _stepManual(int delta) {
    final urls = _resolvedUrls;
    if (urls.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + delta + urls.length) % urls.length;
    });
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    super.dispose();
  }

  String _optimizeCdnUrl(String rawUrl) {
    if (rawUrl.contains('unsplash.com') && !rawUrl.contains('w=')) {
      return '$rawUrl?auto=format&fit=crop&w=${widget.targetCacheWidthPx}&q=80';
    }
    return rawUrl;
  }

  Widget _buildImageForSource(String source) {
    if (LocalImageStore.isLocalKey(source)) {
      final bytes = LocalImageStore.getBytes(source);
      if (bytes == null) return _buildFallback();
      return Image.memory(
        bytes,
        key: ValueKey<String>(source),
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: widget.targetCacheWidthPx,
        errorBuilder: (context, _, _) => _buildFallback(),
      );
    }

    final optimizedUrl = _optimizeCdnUrl(source);
    return Image.network(
      optimizedUrl,
      key: ValueKey<String>(optimizedUrl),
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: widget.targetCacheWidthPx,
      errorBuilder: (context, _, _) => _buildFallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urls = _resolvedUrls;
    if (urls.isEmpty) {
      return _buildFallback();
    }

    final safeIndex = _currentIndex % urls.length;
    final activeSource = urls[safeIndex];

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _buildImageForSource(activeSource),
          ),
          if (widget.showSideArrows && urls.length > 1) ...[
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => _stepManual(-1),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppTokens.textMuted,
                    size: 28,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => _stepManual(1),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTokens.textMuted,
                    size: 28,
                  ),
                ),
              ),
            ),
          ],
          if (widget.showIndicators && urls.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(urls.length, (idx) {
                  final isActive = idx == safeIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 7 : 5,
                    height: isActive ? 7 : 5,
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppTokens.voltAccent
                          : Colors.white.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppTokens.elevatedSurface,
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: Icon(
          widget.fallbackIcon,
          size: widget.iconSize,
          color: AppTokens.textPrimary,
        ),
      ),
    );
  }
}
