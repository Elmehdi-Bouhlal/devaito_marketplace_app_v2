import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Galerie d'images swipeable avec indicateur de page.
class ProductGallery extends StatefulWidget {
  final List<String> images;
  final double height;

  const ProductGallery({
    super.key,
    required this.images,
    this.height = 300,
  });

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final images = widget.images.isEmpty ? <String>[] : widget.images;

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          // ── PageView des images ──────────────────────────────────────
          if (images.isEmpty)
            _Fallback(theme: theme, height: widget.height)
          else
            PageView.builder(
              controller: _controller,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemCount: images.length,
              itemBuilder: (_, i) => CachedNetworkImage(
                imageUrl: images[i],
                width: double.infinity,
                height: widget.height,
                fit: BoxFit.cover,
                placeholder: (_, __) => _shimmer(theme),
                errorWidget: (_, __, ___) => _Fallback(
                  theme: theme,
                  height: widget.height,
                ),
              ),
            ),

          // ── Gradient bas pour lisibilité ─────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 80,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
          ),

          // ── Dots indicator ───────────────────────────────────────────
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentPage == i ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _shimmer(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: widget.height,
      color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE0E0E0),
    );
  }
}

class _Fallback extends StatelessWidget {
  final ThemeData theme;
  final double height;

  const _Fallback({required this.theme, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: theme.colorScheme.primary.withValues(alpha: 0.08),
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 56,
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
