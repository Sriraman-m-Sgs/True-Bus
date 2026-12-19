import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class CurvedBottomNavTab {
  final String label;
  final String? inactiveIconAsset;
  final String? activeIconAsset;
  final IconData? icon;
  final IconData? activeIcon;

  const CurvedBottomNavTab({
    required this.label,
    this.inactiveIconAsset,
    this.activeIconAsset,
    this.icon,
    this.activeIcon,
  });
}

class CurvedBottomNavigationBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<CurvedBottomNavTab> tabs;
  final Color backgroundColor;
  final Color activeBadgeColor;
  final Color primaryColor;

  const CurvedBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.tabs,
    this.backgroundColor = const Color(0xFFE6F9FC),
    this.activeBadgeColor = const Color(0xFFB5F5FC),
    this.primaryColor = const Color(0xFF00A3B4),
  });

  @override
  State<CurvedBottomNavigationBar> createState() =>
      _CurvedBottomNavigationBarState();
}

class _CurvedBottomNavigationBarState extends State<CurvedBottomNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late Animation<double> _animation;

  int _fromIndex = 0;
  int _toIndex = 0;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex;
    _toIndex = widget.currentIndex;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _animation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant CurvedBottomNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _animateToTab(widget.currentIndex);
    }
  }

  void _animateToTab(int targetIndex) {
    if (targetIndex == _toIndex && !_animController.isAnimating) return;

    _fromIndex = _toIndex;
    _toIndex = targetIndex;
    _animController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Widget _buildIcon({
    required CurvedBottomNavTab tab,
    required bool isActive,
    required double size,
  }) {
    final String? asset =
        isActive ? tab.activeIconAsset : tab.inactiveIconAsset;

    // Optical normalization scale factor matching Component 127
    double visualScale = 1.0;
    if (asset != null) {
      final name = asset.toLowerCase();
      if (isActive) {
        if (name.contains('van')) {
          visualScale = 1.05;
        } else if (name.contains('calender')) {
          visualScale = 0.95;
        } else if (name.contains('home')) {
          visualScale = 0.76;
        } else if (name.contains('profile')) {
          visualScale = 0.95;
        }
      } else {
        if (name.contains('van')) {
          visualScale = 1.15;
        } else if (name.contains('profile')) {
          visualScale = 1.0;
        } else if (name.contains('calender')) {
          visualScale = 1.0;
        } else if (name.contains('home')) {
          visualScale = 1.0;
        }
      }
    }

    final double effectiveSize = size * visualScale;

    if (asset != null && asset.isNotEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Image.asset(
            asset,
            width: effectiveSize,
            height: effectiveSize,
            color: widget.primaryColor,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              final IconData fallback = isActive
                  ? (tab.activeIcon ?? tab.icon ?? Icons.circle)
                  : (tab.icon ?? Icons.circle_outlined);
              return Icon(fallback, size: size, color: widget.primaryColor);
            },
          ),
        ),
      );
    }

    final IconData iconData = isActive
        ? (tab.activeIcon ?? tab.icon ?? Icons.circle)
        : (tab.icon ?? Icons.circle_outlined);
    return Icon(iconData, size: size, color: widget.primaryColor);
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    // Component 111 Exact Reference Proportions
    // - Navigation background height: 65.0 (fills edge-to-edge without white gap)
    // - Active bubble diameter: 50.0
    // - Bubble elevation: 14.0 above the background (protruding cleanly via Clip.none)
    // - Notch dip depth: 26.0 (cupping the circular bubble)
    const double barHeight = 65.0;
    const double bubbleDiameter = 50.0;
    const double bubbleRadius = bubbleDiameter / 2.0;
    const double dipDepth = 26.0;
    const double bubbleElevation = 14.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final int count = widget.tabs.length;
        if (count == 0) return const SizedBox.shrink();

        final double tabWidth = width / count;
        final double sWidth = (tabWidth * 0.40).clamp(34.0, 40.0);

        return SizedBox(
          width: width,
          height: barHeight + bottomPadding,
          child: AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              final double t =
                  _animController.isAnimating ? _animation.value : 1.0;

              // Active tab column position (no horizontal slide across intermediate tabs)
              final double activeCenterX = (_toIndex + 0.5) * tabWidth;

              // Vertical travel: starts down inside the scoop and rises UP to -bubbleElevation
              final double verticalOffset =
                  _animController.isAnimating ? (1.0 - t) * 24.0 : 0.0;
              final double dipProgress =
                  _animController.isAnimating ? (0.4 + 0.6 * t) : 1.0;

              final isDark = Theme.of(context).brightness == Brightness.dark;
              final effectiveBg =
                  isDark ? Theme.of(context).colorScheme.surface : widget.backgroundColor;
              final effectiveBadgeBg =
                  isDark ? Theme.of(context).colorScheme.surface : widget.activeBadgeColor;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // 1. Custom Curved Background with smooth concave notch cupping the rising bubble
                  Positioned.fill(
                    child: CustomPaint(
                      size: Size(width, barHeight + bottomPadding),
                      painter: _CurvedBarPainter(
                        activeCenterX: activeCenterX,
                        flatTop: 0.0,
                        dipDepth: dipDepth * dipProgress,
                        sWidth: sWidth,
                        backgroundColor: effectiveBg,
                      ),
                    ),
                  ),

                  // 2. Inactive Tabs Row (Icon + Label directly below, aligned horizontally)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 6.0,
                    height: barHeight - 6.0,
                    child: Row(
                      children: List.generate(count, (index) {
                        final tab = widget.tabs[index];
                        final double opacity;
                        if (index == _toIndex) {
                          opacity = _animController.isAnimating
                              ? (1.0 - t).clamp(0.0, 1.0)
                              : 0.0;
                        } else if (index == _fromIndex) {
                          opacity = _animController.isAnimating
                              ? t.clamp(0.0, 1.0)
                              : 1.0;
                        } else {
                          opacity = 1.0;
                        }

                        return Expanded(
                          child: GestureDetector(
                            key: ValueKey('nav_tab_$index'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (_toIndex != index) {
                                HapticFeedback.lightImpact();
                                widget.onTap(index);
                              }
                            },
                            child: Center(
                              child: Opacity(
                                opacity: opacity,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildIcon(
                                      tab: tab,
                                      isActive: false,
                                      size: 22.0,
                                    ),
                                    const SizedBox(height: 4.0),
                                    Text(
                                      tab.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1E2022),
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  // 3. Elevated Active Circular Bubble - rises from inside scoop UP to float above bar
                  Positioned(
                    left: activeCenterX - bubbleRadius,
                    top: -bubbleElevation + verticalOffset,
                    child: GestureDetector(
                      onTap: () {
                        widget.onTap(_toIndex);
                      },
                      child: Opacity(
                        opacity: _animController.isAnimating
                            ? (0.3 + 0.7 * t).clamp(0.0, 1.0)
                            : 1.0,
                        child: Transform.scale(
                          scale: _animController.isAnimating
                              ? (0.8 + 0.2 * t)
                              : 1.0,
                          child: Container(
                            width: bubbleDiameter,
                            height: bubbleDiameter,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: effectiveBadgeBg,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF007A87)
                                      .withValues(alpha: 0.25),
                                  blurRadius: 7.0,
                                  offset: const Offset(0, 3.0),
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.10),
                                  blurRadius: 4.0,
                                  offset: const Offset(0, 1.5),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  _animController.isAnimating
                                      ? (1.0 - t) * 14.0
                                      : 0.0,
                                ),
                                child: _buildIcon(
                                  tab: widget.tabs[_toIndex],
                                  isActive: true,
                                  size: 27.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Precise Component 111 custom painter
/// Forms a smooth continuous concave scoop directly under the elevated circular bubble.
class _CurvedBarPainter extends CustomPainter {
  final double activeCenterX;
  final double flatTop;
  final double dipDepth;
  final double sWidth;
  final Color backgroundColor;

  _CurvedBarPainter({
    required this.activeCenterX,
    required this.flatTop,
    required this.dipDepth,
    required this.sWidth,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = activeCenterX;
    final double dipBottom = flatTop + dipDepth;

    final double notchStart = (cx - sWidth).clamp(0.0, w);
    final double notchEnd = (cx + sWidth).clamp(0.0, w);

    final Path path = Path();
    path.moveTo(0, h);
    path.lineTo(0, flatTop);

    if (notchStart > 0) {
      path.lineTo(notchStart, flatTop);
    }

    // Cubic Bézier curve dipping down into the concave scoop
    path.cubicTo(
      notchStart + sWidth * 0.40,
      flatTop,
      cx - sWidth * 0.45,
      dipBottom,
      cx,
      dipBottom,
    );

    // Cubic Bézier curve rising smoothly back up to flatTop
    path.cubicTo(
      cx + sWidth * 0.45,
      dipBottom,
      notchEnd - sWidth * 0.40,
      flatTop,
      notchEnd,
      flatTop,
    );

    if (notchEnd < w) {
      path.lineTo(w, flatTop);
    }

    path.lineTo(w, h);
    path.close();

    // 1. Subtle elevation shadow along the bar edge
    canvas.drawShadow(
      path,
      const Color(0xFF003840).withValues(alpha: 0.08),
      3.0,
      false,
    );

    // 2. Bar background fill (Light cyan #E6F9FC)
    final Paint fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // 3. Drop shadow crescent inside the scoop cradling the active bubble (matching Image 2)
    final Path crescentPath = Path();
    crescentPath.moveTo(cx - sWidth * 0.68, flatTop + dipDepth * 0.42);
    crescentPath.cubicTo(
      cx - sWidth * 0.32,
      dipBottom + 3.0,
      cx + sWidth * 0.32,
      dipBottom + 3.0,
      cx + sWidth * 0.68,
      flatTop + dipDepth * 0.42,
    );
    crescentPath.cubicTo(
      cx + sWidth * 0.28,
      dipBottom - 2.0,
      cx - sWidth * 0.28,
      dipBottom - 2.0,
      cx - sWidth * 0.68,
      flatTop + dipDepth * 0.42,
    );
    crescentPath.close();

    final Paint crescentPaint = Paint()
      ..color = const Color(0xFF4A626C).withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawPath(crescentPath, crescentPaint);
  }

  @override
  bool shouldRepaint(covariant _CurvedBarPainter oldDelegate) {
    return oldDelegate.activeCenterX != activeCenterX ||
        oldDelegate.flatTop != flatTop ||
        oldDelegate.dipDepth != dipDepth ||
        oldDelegate.sWidth != sWidth ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
