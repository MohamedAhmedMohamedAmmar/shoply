import 'package:flutter/material.dart';

import 'shoply_components.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({
    super.key,
    required this.onComplete,
    required this.onSkip,
  });

  final VoidCallback onComplete;
  final VoidCallback onSkip;

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  static const _slides = [
    _OnboardingSlide(
      icon: Icons.local_shipping_outlined,
      badge: '4.9 Rating',
      title: 'Fast & free delivery',
      description:
          'Get your favorite products delivered to your door in just a few days.',
      tag: 'Free shipping',
    ),
    _OnboardingSlide(
      icon: Icons.favorite_border,
      badge: 'Made for you',
      title: 'Find things you love',
      description:
          'Explore a hand-picked collection of products for every day.',
      tag: 'Shop your style',
    ),
    _OnboardingSlide(
      icon: Icons.payments_outlined,
      badge: 'Shop with ease',
      title: 'Pay when it arrives',
      description:
          'Place your order with confidence and pay by cash on delivery.',
      tag: 'Cash on delivery',
    ),
  ];

  final _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _slides.length - 1) {
      widget.onComplete();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: widget.onSkip,
              child: const Text(
                'Skip',
                style: TextStyle(color: shoplyMuted, fontSize: 12),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) =>
                  _OnboardingSlideView(slide: _slides[index]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: index == _page ? 16 : 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == _page
                            ? shoplyPrimary
                            : const Color(0xFFD8DBE5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ShoplyPrimaryButton(
                  label: _page == _slides.length - 1 ? 'Get started' : 'Next',
                  onPressed: _next,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      children: [
        Expanded(
          flex: 6,
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 330,
                  maxHeight: 330,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0FF),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 148,
                      height: 148,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x1D23275A),
                            blurRadius: 18,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(slide.icon, size: 76, color: shoplyPrimary),
                    ),
                    Positioned(
                      left: 18,
                      top: 18,
                      child: _FloatingTag(
                        icon: Icons.star,
                        label: slide.badge,
                        iconColor: const Color(0xFFFF9F43),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 18,
                      child: _FloatingTag(
                        icon: Icons.local_offer_outlined,
                        label: slide.tag,
                        iconColor: shoplyPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          slide.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: shoplyInk,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          slide.description,
          textAlign: TextAlign.center,
          style: const TextStyle(color: shoplyMuted, height: 1.5, fontSize: 13),
        ),
        const Spacer(flex: 2),
      ],
    ),
  );
}

class _FloatingTag extends StatelessWidget {
  const _FloatingTag({
    required this.icon,
    required this.label,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.tag,
  });

  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final String tag;
}
