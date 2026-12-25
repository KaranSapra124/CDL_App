import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/mock_data.dart';
import '../core/portal_repository.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

/// Support tab: raise a ticket, see your tickets and their replies, and answer support.
class SupportTab extends StatefulWidget {
  const SupportTab({super.key});

  @override
  State<SupportTab> createState() => _SupportTabState();
}

class _SupportTabState extends State<SupportTab> {
  final _message = TextEditingController();
  String _topic = kTicketTopics.first;
  String? _formErr;
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _message.text.trim();
    if (text.isEmpty) {
      setState(() => _formErr = 'Please describe your issue');
      return;
    }
    setState(() {
      _formErr = null;
      _sending = true;
    });
    try {
      await AppScope.of(context).raiseTicket(_topic, text);
      _message.clear();
      if (mounted) toast(context, 'Ticket submitted. Reply within 24 hours');
    } on ApiException catch (e) {
      if (mounted) setState(() => _formErr = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final open = s.tickets.where(s.isOpenTicket).length;
    final closed = s.tickets.length - open;
    final shown = s.tickets.where((t) {
      if (s.ticketFilter == 'Open') return s.isOpenTicket(t);
      if (s.ticketFilter == 'Closed') return !s.isOpenTicket(t);
      return true;
    }).toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const TopHead(children: [
          Eyebrow('Help centre'),
          SizedBox(height: 6),
          Text('Support', style: kH2),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  _Contact('Live chat', 'Online', C.ok),
                  SizedBox(width: 8),
                  _Contact('WhatsApp', '+91 97171…', C.ok),
                  SizedBox(width: 8),
                  _Contact('Call back', '10am–7pm', C.blue),
                ],
              ),
              const SizedBox(height: 22),
              const Eyebrow('Raise a ticket'),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 12.5, color: C.sub, height: 1.5),
                  children: [
                    const TextSpan(text: 'Your Student ID '),
                    TextSpan(
                      text: s.sid,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: C.gold),
                    ),
                    const TextSpan(text: ' is attached automatically.'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _topic,
                isExpanded: true,
                dropdownColor: C.card,
                items: [for (final t in kTicketTopics) DropdownMenuItem(value: t, child: Text(t))],
                onChanged: (v) => setState(() => _topic = v ?? _topic),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _message,
                minLines: 3,
                maxLines: 3,
                maxLength: 5000,
                decoration: InputDecoration(hintText: 'Describe your issue', errorText: _formErr),
              ),
              const SizedBox(height: 12),
              GoldButton(label: _sending ? 'Sending…' : 'Submit ticket', onPressed: _sending ? null : _submit),
              const SizedBox(height: 24),
              const Eyebrow('Your tickets'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChipBtn(
                    label: 'All (${s.tickets.length})',
                    selected: s.ticketFilter == 'All',
                    onTap: () => s.setTicketFilter('All'),
                  ),
                  FilterChipBtn(
                    label: 'Open ($open)',
                    selected: s.ticketFilter == 'Open',
                    onTap: () => s.setTicketFilter('Open'),
                  ),
                  FilterChipBtn(
                    label: 'Closed ($closed)',
                    selected: s.ticketFilter == 'Closed',
                    onTap: () => s.setTicketFilter('Closed'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (shown.isEmpty)
                const SubText('No tickets here.', size: 13)
              else
                for (final t in shown) _TicketCard(ticket: t, isOpen: s.isOpenTicket(t)),
              const SizedBox(height: 22),
              const Eyebrow('FAQs'),
              const SizedBox(height: 10),
              for (final f in faqItems) _Faq(q: f.$1, a: f.$2),
            ],
          ),
        ),
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact(this.label, this.status, this.color);

  final String label;
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: C.card,
            border: Border.all(color: C.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.sub)),
              const SizedBox(height: 6),
              Pill(status, color),
            ],
          ),
        ),
      );
}

String _date(DateTime? t) {
  if (t == null) return '';
  final local = t.toLocal();
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]}';
}

class _TicketCard extends StatefulWidget {
  const _TicketCard({required this.ticket, required this.isOpen});

  final SupportTicket ticket;
  final bool isOpen;

  @override
  State<_TicketCard> createState() => _TicketCardState();
}

class _TicketCardState extends State<_TicketCard> {
  final _reply = TextEditingController();
  bool _sending = false;
  String? _err;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send(AppState s) async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _sending = true;
      _err = null;
    });
    try {
      await s.replyTicket(widget.ticket.id, text);
      _reply.clear();
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final t = widget.ticket;
    final expanded = s.openTicket == '${t.id}';
    final thread = s.threads[t.id];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: C.card,
        border: Border.all(color: C.line),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () async {
              s.toggleTicket(t.id);
              if (s.openTicket == '${t.id}') {
                try {
                  await s.loadThread(t.id);
                } on ApiException catch (e) {
                  if (context.mounted) toast(context, e.message);
                }
              }
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(
                            text: t.reference.isEmpty ? '#${t.id}' : t.reference,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          TextSpan(
                            text: ' · ${_date(t.createdAt)}',
                            style: const TextStyle(fontSize: 12, color: C.sub),
                          ),
                        ])),
                        SubText(t.subject.isEmpty ? t.category : t.subject, size: 12.5),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Pill(t.statusLabel, widget.isOpen ? C.gold : C.ok),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: thread == null
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: SubText('Loading conversation…', size: 13),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final m in thread.messages) ...[
                          Eyebrow(m.fromStudent ? 'You wrote' : 'Support reply'),
                          const SizedBox(height: 4),
                          Text(m.body, style: const TextStyle(fontSize: 13, height: 1.5)),
                          const SizedBox(height: 10),
                        ],
                        if (thread.messages.isEmpty)
                          const SubText('Awaiting reply. We usually respond within 24 hours.', size: 13),
                        TextField(
                          controller: _reply,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 5000,
                          decoration: InputDecoration(hintText: 'Add a message', errorText: _err),
                        ),
                        const SizedBox(height: 8),
                        GoldButton(
                          label: _sending ? 'Sending…' : 'Send message',
                          small: true,
                          onPressed: _sending ? null : () => _send(s),
                        ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}

class _Faq extends StatefulWidget {
  const _Faq({required this.q, required this.a});

  final String q;
  final String a;

  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: C.card,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(widget.q, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 10),
                    Text(_open ? '–' : '+', style: const TextStyle(color: C.gold, fontSize: 18)),
                  ],
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: SubText(widget.a, size: 13),
              ),
          ],
        ),
      );
}
