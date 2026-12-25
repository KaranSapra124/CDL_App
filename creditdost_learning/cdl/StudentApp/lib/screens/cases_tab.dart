import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

/// Case studies tab: filter chips and the list of uploaded credit reports (all free).
class CasesTab extends StatelessWidget {
  const CasesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.caseStudies.where((c) => s.caseFilter == 'All' || c.issue == s.caseFilter).toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const TopHead(children: [
          Eyebrow('Practice library'),
          SizedBox(height: 6),
          Text('Case studies', style: kH2),
          SizedBox(height: 4),
          SubText('Credit reports uploaded by admin. Study each issue and how it was resolved.', size: 13),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: s.caseIssues.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => FilterChipBtn(
              label: s.caseIssues[i],
              selected: s.caseFilter == s.caseIssues[i],
              onTap: () => s.setCaseFilter(s.caseIssues[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            children: [
              for (final c in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _CaseCard(c: c),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.c});

  final CaseStudy c;

  @override
  Widget build(BuildContext context) => Material(
        color: C.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openCase(context, c),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Pill(c.issue, C.vio),
                    const Spacer(),
                    const Pill('FREE', C.ok),
                  ],
                ),
                const SizedBox(height: 8),
                Text(c.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Score(before: c.before, after: c.after),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${c.bureau} · ${c.date}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12, color: C.sub),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class _Score extends StatelessWidget {
  const _Score({required this.before, required this.after, this.size = 15});

  final int before;
  final int after;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$before', style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: C.bad)),
          const SizedBox(width: 6),
          Text('→', style: TextStyle(fontSize: size, color: C.sub)),
          const SizedBox(width: 6),
          Text('$after', style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: C.ok)),
        ],
      );
}

/// Opens a case study page (also used by the class tab strip).
void openCase(BuildContext context, CaseStudy c) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => CaseDetailScreen(c: c)));
}

/// One case: score change, the report extract with the issue rows in red, and the fix steps.
class CaseDetailScreen extends StatelessWidget {
  const CaseDetailScreen({super.key, required this.c});

  final CaseStudy c;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: BackLink('← Back', onTap: () => Navigator.of(context).pop()),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    Pill(c.issue, C.vio),
                    const SizedBox(height: 8),
                    Text(c.title, style: kH2),
                    const SizedBox(height: 4),
                    SubText('${c.id} · ${c.bureau} · added by admin ${c.date}'),
                    const SizedBox(height: 14),
                    Panel(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Eyebrow('Score'),
                                const SizedBox(height: 4),
                                _Score(before: c.before, after: c.after, size: 22),
                              ],
                            ),
                          ),
                          Pill('+${c.after - c.before}', C.ok),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Eyebrow('Credit report extract (red = issue)'),
                    const SizedBox(height: 8),
                    Panel(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                      child: Column(
                        children: [
                          const _TableRow(left: 'Account', right: 'Status', header: true),
                          for (final r in c.rows) _TableRow(left: r.account, right: r.status, flag: r.flag),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SubText('Full report PDF: ${c.id}_report.pdf (client details hidden)', size: 12),
                    const SizedBox(height: 16),
                    const Eyebrow('What was wrong'),
                    const SizedBox(height: 6),
                    SubText(c.found),
                    const SizedBox(height: 16),
                    const Eyebrow('How it was fixed'),
                    const SizedBox(height: 2),
                    for (var i = 0; i < c.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Dot(Text('${i + 1}')),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(c.steps[i], style: const TextStyle(fontSize: 14, height: 1.5)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Panel(
                      border: C.ok.withValues(alpha: .4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Eyebrow('Result'),
                          const SizedBox(height: 4),
                          Text(c.result, style: const TextStyle(fontSize: 14, height: 1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.left, required this.right, this.header = false, this.flag = false});

  final String left;
  final String right;
  final bool header;
  final bool flag;

  @override
  Widget build(BuildContext context) {
    final style = header
        ? const TextStyle(fontSize: 11, letterSpacing: .6, color: C.mut, fontWeight: FontWeight.w600)
        : const TextStyle(fontSize: 12.5, height: 1.4);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: flag ? C.bad.withValues(alpha: .08) : null,
        border: Border(bottom: BorderSide(color: header ? Colors.transparent : C.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 5, child: Text(header ? left.toUpperCase() : left, style: style)),
          Expanded(flex: 6, child: Text(header ? right.toUpperCase() : right, style: style)),
        ],
      ),
    );
  }
}
