import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.6, -1),
            radius: 0.9,
            colors: [Color(0x29D4AF37), Color(0x00D4AF37)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: goldGradient, borderRadius: BorderRadius.circular(20)),
                  child: const Text('C', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: C.ink)),
                ),
                const SizedBox(height: 22),
                const Eyebrow('Credit Saar', color: C.gold),
                const SizedBox(height: 10),
                const Text('Become a Credit Repair Consultant', style: kH1),
                const SizedBox(height: 12),
                const SubText(
                  'Learn in your own language. Watch the free demo, practise on real case studies and get certified.',
                ),
                const SizedBox(height: 30),
                GoldButton(label: 'Get started', onPressed: () => s.go(AppScreen.login)),
                const SizedBox(height: 14),
                const SizedBox(
                  width: double.infinity,
                  child: SubText(
                    'Available in Hindi, English, Tamil, Telugu, Kannada, Malayalam, Marathi, Bengali and Gujarati',
                    size: 12.5,
                    align: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
