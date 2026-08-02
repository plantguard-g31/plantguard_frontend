import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF3A5732),
                  Color(0xFF1B3821),
                  Color(0xFF0C2012),
                  Color(0xFF061009),
                ],
                stops: [0, 0.35, 0.72, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: -120,
          left: -80,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB0E48C).withValues(alpha: 0.14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFB0E48C).withValues(alpha: 0.18),
                  blurRadius: 120,
                  spreadRadius: 40,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 220,
          right: -120,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF5F9D54).withValues(alpha: 0.12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5F9D54).withValues(alpha: 0.16),
                  blurRadius: 110,
                  spreadRadius: 30,
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.15,
                colors: [Colors.transparent, Color(0x99020703)],
                stops: [0.38, 1],
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}
