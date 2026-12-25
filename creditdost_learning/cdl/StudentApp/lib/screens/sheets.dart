import 'package:flutter/material.dart';

import '../core/portal_repository.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

// Notifications sheet (bell in the app header). Shows the emails the backend sent to the student.
Future<void> showNotifications(BuildContext context) => showCdSheet<void>(context, (_) => const _NotesSheet());

class _NotesSheet extends StatelessWidget {
  const _NotesSheet();

  static String _when(DateTime? t) {
    if (t == null) return '';
    final local = t.toLocal();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Notifications', style: kH2)),
            if (s.notices.isNotEmpty) BackLink('Mark all read', onTap: s.readAll),
          ],
        ),
        const SizedBox(height: 6),
        if (s.notices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: SubText('No notifications yet.', size: 13),
          ),
        for (final n in s.notices) _NoticeRow(notice: n, read: s.readNotices.contains(n.id)),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice, required this.read});

  final AppNotice notice;
  final bool read;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6, right: 10),
              decoration: BoxDecoration(color: read ? C.line : C.gold, shape: BoxShape.circle),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notice.subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  SubText(notice.body, size: 13),
                  const SizedBox(height: 3),
                  Text(_NotesSheet._when(notice.sentAt), style: const TextStyle(fontSize: 11, color: C.mut)),
                ],
              ),
            ),
          ],
        ),
      );
}

// Language sheet (opened from the class tab, the profile and the video player).
Future<void> showLanguageSheet(BuildContext context) => showCdSheet<void>(context, (_) => const _LangSheet());

class _LangSheet extends StatelessWidget {
  const _LangSheet();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Eyebrow('Video language'),
        const SizedBox(height: 4),
        const Text('Change language', style: kH2),
        const SizedBox(height: 6),
        const SubText(
          'Saved to your profile. Your progress and watch position stay the same. You can change it again anytime.',
          size: 13,
        ),
        const SizedBox(height: 14),
        for (final l in s.langChoices)
          InkWell(
            onTap: () {
              final name = l.$2;
              Navigator.of(context).pop();
              s.setLang(l.$1);
              toast(context, 'Language changed to $name');
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.rowLine))),
              child: Row(
                children: [
                  Expanded(child: Text(l.$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                  if (l.$1 == s.langCode) const Pill('Selected', C.ok),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
