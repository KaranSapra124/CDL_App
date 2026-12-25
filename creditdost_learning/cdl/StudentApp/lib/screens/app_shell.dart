import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'app_scope.dart';
import 'cases_tab.dart';
import 'certificate_tab.dart';
import 'class_tab.dart';
import 'payment_tab.dart';
import 'profile_screen.dart';
import 'sheets.dart';
import 'support_tab.dart';
import 'widgets.dart';

/// Five tabs with the avatar and bell on top, as in the prototype's #app.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const _items = <(String, IconData)>[
    ('Class', Icons.play_circle_outline_rounded),
    ('Payment', Icons.credit_card_outlined),
    ('Case Studies', Icons.description_outlined),
    ('Certificate', Icons.workspace_premium_outlined),
    ('Support', Icons.headset_mic_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: s.tab,
              children: const [ClassTab(), PaymentTab(), CasesTab(), CertificateTab(), SupportTab()],
            ),
            Positioned(
              top: 10,
              right: 66,
              child: _AvatarButton(
                initials: s.initials,
                photo: s.avatar,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
              ),
            ),
            Positioned(
              top: 10,
              right: 14,
              child: _BellButton(count: s.unread, onTap: () => showNotifications(context)),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: C.bg2, border: Border(top: BorderSide(color: C.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavItem(
                      label: _items[i].$1,
                      icon: _items[i].$2,
                      selected: s.tab == i,
                      onTap: () => s.goTab(i),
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

class _NavItem extends StatelessWidget {
  const _NavItem({required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? C.gold : C.mut;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.initials, required this.onTap, this.photo});

  final String initials;
  final VoidCallback onTap;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(gradient: goldGradient, shape: BoxShape.circle),
            child: photo != null
                ? Image.memory(photo!, fit: BoxFit.cover, width: 44, height: 44)
                : Text(
                    initials,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: C.ink),
                  ),
          ),
        ),
      );
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: C.card,
              shape: BoxShape.circle,
              border: Border.all(color: C.line),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 22, color: C.text),
                if (count > 0)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: C.red,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: C.bg, width: 2),
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
