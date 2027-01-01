import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Branded loading screen shown while the saved session is being checked.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: Curves.elasticOut,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.25, 1, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _intro.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned(
            top: -110,
            right: -95,
            child: _GlowCircle(size: 270, color: Color(0x332A9D79)),
          ),
          const Positioned(
            bottom: -135,
            left: -110,
            child: _GlowCircle(size: 300, color: Color(0x223F8F7B)),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _intro,
              builder: (context, child) => Opacity(
                opacity: _fade.value,
                child: Transform.translate(
                  offset: Offset(0, 18 * (1 - _fade.value)),
                  child: child,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 176,
                    height: 176,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (!reduceMotion)
                          AnimatedBuilder(
                            animation: _orbit,
                            builder: (context, child) => Transform.rotate(
                              angle: _orbit.value * 2 * math.pi,
                              child: child,
                            ),
                            child: CustomPaint(
                              size: const Size(160, 160),
                              painter: _OrbitPainter(),
                            ),
                          ),
                        ScaleTransition(
                          scale: reduceMotion
                              ? const AlwaysStoppedAnimation(1)
                              : _logoScale,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF16745C),
                                  AppColors.primary,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.24),
                                  blurRadius: 30,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.pets_rounded,
                              size: 54,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Positioned(
                          top: 12,
                          right: 18,
                          child: _Sparkle(),
                        ),
                        const Positioned(
                          bottom: 16,
                          left: 15,
                          child: _Sparkle(size: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'PAWSAGE',
                    style: TextStyle(
                      fontSize: 30,
                      letterSpacing: 4.2,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'A happier, healthier life for every pet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 34),
                  SizedBox(
                    width: 118,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: const LinearProgressIndicator(
                        minHeight: 3,
                        backgroundColor: AppColors.primarySoft,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Getting things ready...',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                      letterSpacing: 0.5,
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

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({this.size = 15});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.auto_awesome_rounded,
      size: size,
      color: const Color(0xFFB18B43),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.primary.withValues(alpha: 0.18);

    canvas.drawCircle(center, 72, paint);

    final dotPaint = Paint()..color = const Color(0xFFB18B43);
    canvas.drawCircle(Offset(center.dx, center.dy - 72), 4, dotPaint);
    canvas.drawCircle(Offset(center.dx + 72, center.dy), 2.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) => false;
}
