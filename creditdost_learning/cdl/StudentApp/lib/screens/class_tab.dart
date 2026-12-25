import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'cases_tab.dart' show openCase;
import 'sheets.dart';
import 'video_screen.dart';
import 'widgets.dart';

/// Class tab: the course from the backend. Free preview at the top, the other modules below,
/// the case study strip and the unlock bar until the student is enrolled.
class ClassTab extends StatelessWidget {
  const ClassTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.detail == null) {
      return _Empty(
        loading: s.loading,
        error: s.loadError,
        onRetry: s.loadHome,
      );
    }
    final total = s.modules.length;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: s.loadHome,
            child: ListView(
              padding: EdgeInsets.zero,
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                TopHead(children: [
                  const SubText('Welcome', size: 12.5),
                  const SizedBox(height: 2),
                  Text('Hello, ${s.firstName}', style: kH2),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(child: SubText('Your progress', size: 12)),
                      Text(
                        '${s.doneCount} of $total done',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.gold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressLine(value: total == 0 ? 0 : s.doneCount / total),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChipBtn(
                      label: 'Language: ${s.lang} · Change',
                      onTap: () => showLanguageSheet(context),
                    ),
                  ),
                ]),
                if (s.demo != null) ...[
                  const SectionHead('Start here · Free demo', trailing: Pill('FREE', C.ok)),
                  _DemoCard(module: s.demo!),
                ],
                SectionHead(
                  'Full course videos',
                  trailing: Pill(
                    s.enrolled ? 'Enrolled' : '${s.lessons.length} locked',
                    s.enrolled ? C.ok : C.gold,
                  ),
                ),
                for (final m in s.lessons) _LessonRow(module: m, number: s.lessons.indexOf(m) + 1),
                SectionHead(
                  'Case studies',
                  trailing: TextButton(
                    onPressed: () => s.goTab(2),
                    child: const Text('See all', style: TextStyle(color: C.gold, fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: SubText('Real credit reports uploaded by our team, covering every type of issue.', size: 13),
                ),
                SizedBox(
                  height: 132,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: s.caseStudies.length > 5 ? 5 : s.caseStudies.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _CaseMini(c: s.caseStudies[i]),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        if (!s.paid) const _UnlockBar(),
      ],
    );
  }
}

/// Shown until the course loads, or when the server could not be reached.
class _Empty extends StatelessWidget {
  const _Empty({required this.loading, required this.error, required this.onRetry});

  final bool loading;
  final String? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator(color: C.gold));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SubText(error ?? 'No course is available yet.', align: TextAlign.center),
            const SizedBox(height: 16),
            GoldButton(label: 'Try again', small: true, onPressed: () => onRetry()),
          ],
        ),
      ),
    );
  }
}

String _minutes(ModuleItem m) {
  final s = m.durationSeconds ?? 0;
  return s == 0 ? '' : '${(s / 60).round()} min';
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.module});

  final ModuleItem module;

  @override
  Widget build(BuildContext context) {
    final playable = module.playable;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.gold.withValues(alpha: .35)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: playable ? () => openVideo(context, module) : null,
            child: Container(
              height: 168,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF0D2A4D), Color(0xFF1B4170)]),
              ),
              child: Stack(
                children: [
                  const Positioned(top: 12, left: 12, child: Pill('FREE DEMO', C.ok)),
                  Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .18),
                        border: Border.all(color: Colors.white.withValues(alpha: .5), width: 2),
                      ),
                      child: Icon(playable ? Icons.play_arrow_rounded : Icons.hourglass_empty_rounded,
                          color: Colors.white, size: 32),
                    ),
                  ),
                  if (_minutes(module).isNotEmpty)
                    Positioned(
                      bottom: 10,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5), borderRadius: BorderRadius.circular(6)),
                        child: Text(_minutes(module), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(module.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const SubText(
                  'Free to watch. Unlock the full course for ₹5,000 + GST to continue after this lesson.',
                  size: 13,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.module, required this.number});

  final ModuleItem module;
  final int number;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final done = module.completed;
    final IconData icon = done
        ? Icons.check_rounded
        : module.playable
            ? Icons.play_arrow_rounded
            : Icons.lock_outline_rounded;
    final mins = _minutes(module);
    return InkWell(
      onTap: () {
        if (module.playable) {
          openVideo(context, module);
        } else if (!s.paid) {
          s.goTab(1);
        } else {
          toast(
            context,
            module.locked
                ? 'Finish the previous lesson to unlock this one.'
                : 'This lesson is still being prepared.',
          );
        }
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.rowLine))),
        child: Row(
          children: [
            FutureBuilder<List<int>?>(
              future: module.hasThumbnail ? s.repo.moduleThumbnailBytes(module.id) : Future.value(null),
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                return Container(
                  width: 58,
                  height: 42,
                  alignment: Alignment.center,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: done ? C.ok.withValues(alpha: .15) : C.chipBg, borderRadius: BorderRadius.circular(10)),
                  child: bytes != null
                      ? Stack(fit: StackFit.expand, alignment: Alignment.center, children: [Image.memory(Uint8List.fromList(bytes), fit: BoxFit.cover), ColoredBox(color: Colors.black26, child: Icon(icon, size: 18, color: Colors.white))])
                      : Icon(icon, size: 18, color: done ? C.ok : C.sub),
                );
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. ${module.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    [if (mins.isNotEmpty) mins, if (module.locked) 'Locked', if (!module.locked && !module.ready) 'Processing']
                        .join(' · '),
                    style: const TextStyle(fontSize: 12, color: C.mut),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Labels follow the server's flags only: locked, or the video is not processed yet.
            if (done)
              const Pill('Done', C.ok)
            else if (module.playable)
              Pill(module.watchedSeconds > 0 ? 'Resume' : 'Play', C.blue)
            else if (module.locked)
              const Pill('Locked', C.gold)
            else
              const Pill('Processing', C.mut),
          ],
        ),
      ),
    );
  }
}

class _CaseMini extends StatelessWidget {
  const _CaseMini({required this.c});

  final CaseStudy c;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 220,
        child: Material(
          color: C.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: C.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => openCase(context, c),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Pill(c.issue, C.vio),
                  const SizedBox(height: 8),
                  Text(
                    c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  SubText('${c.bureau} · ${c.before} → ${c.after}', size: 12),
                ],
              ),
            ),
          ),
        ),
      );
}

class _UnlockBar extends StatelessWidget {
  const _UnlockBar();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2A2208), Color(0xFF1A2E0A)]),
        border: Border.all(color: C.gold.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unlock all ${s.lessons.length} videos', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                SubText('₹5,000 + GST · ${s.lessons.length} lessons', size: 11.5),
              ],
            ),
          ),
          GoldButton(label: 'Pay now', small: true, onPressed: () => s.goTab(1)),
        ],
      ),
    );
  }
}
