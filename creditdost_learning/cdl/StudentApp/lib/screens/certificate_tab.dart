import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

/// Certificate tab: unlocks after payment and all 17 paid videos. Download is mocked.
class CertificateTab extends StatelessWidget {
  const CertificateTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ready = s.certReady;
    final lessonCount = s.lessons.length;
    final steps = [
      ('Enrol and pay', s.paid),
      ('Complete all $lessonCount videos', s.allLessonsDone),
      ('Download certificate', ready),
    ];
    final firstOpen = steps.indexWhere((x) => !x.$2);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const TopHead(children: [
          Eyebrow('Achievement'),
          SizedBox(height: 6),
          Text('Certificate', style: kH2),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            children: [
              Panel(
                padding: const EdgeInsets.all(18),
                border: C.gold.withValues(alpha: .35),
                gradient: const LinearGradient(colors: [Color(0xFF1A2E0A), Color(0xFF122530)]),
                child: Column(
                  children: [
                    const Eyebrow('Credit Saar', color: C.gold),
                    const SizedBox(height: 8),
                    const Text('Certified Credit Repair Consultant',
                        textAlign: TextAlign.center, style: kH2),
                    const SizedBox(height: 4),
                    SubText('${s.name.isEmpty ? 'Your name' : s.name} · ${s.sid}', align: TextAlign.center),
                    const SizedBox(height: 12),
                    Pill(
                      ready ? 'Ready' : 'Locked · ${s.paidDone} of $lessonCount videos done',
                      ready ? C.ok : C.gold,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      steps[i].$2
                          ? Dot(const Icon(Icons.check_rounded, size: 16, color: C.ok),
                              bg: C.ok.withValues(alpha: .18), fg: C.ok)
                          : Dot(Text('${i + 1}'),
                              bg: i == firstOpen ? C.gold.withValues(alpha: .2) : C.chipBg,
                              fg: i == firstOpen ? C.gold : C.mut),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            steps[i].$1,
                            style: TextStyle(fontSize: 14, color: steps[i].$2 ? C.ok : C.text),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              if (ready)
                GoldButton(
                  label: 'Download certificate (PDF)',
                  // The backend issues certificates from the admin side only, with no student download yet.
                  onPressed: () => toast(context, 'Your certificate is issued by the Credit Saar team. Download will open here soon.'),
                )
              else
                GoldButton(
                  label: s.paid ? 'Continue learning' : 'Unlock the course',
                  onPressed: () => s.goTab(s.paid ? 0 : 1),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
