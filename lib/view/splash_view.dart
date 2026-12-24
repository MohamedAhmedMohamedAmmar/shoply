import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'shoply_components.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key, required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: shoplyPrimary,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            const Positioned(
              top: -90,
              left: -90,
              child: _SplashCircle(diameter: 250),
            ),
            const Positioned(
              right: -90,
              bottom: 80,
              child: _SplashCircle(diameter: 260),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              child: Column(
                children: [
                  const Spacer(),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 16,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/figma/logo.svg',
                            width: 66,
                            height: 66,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Shoply',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Everything you love, delivered.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFE8E7FF),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth > 500
                          ? 420
                          : double.infinity,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: onGetStarted,
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right, size: 20),
                        label: const Text('Get Started'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: shoplyPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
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

class _SplashCircle extends StatelessWidget {
  const _SplashCircle({required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) => Container(
    width: diameter,
    height: diameter,
    decoration: const BoxDecoration(
      color: Color(0x1EFFFFFF),
      shape: BoxShape.circle,
    ),
  );
}
