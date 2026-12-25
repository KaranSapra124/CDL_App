import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

/// Payment tab: the full course price, and the receipt once the student is enrolled.
/// TODO(backend): create a Cashfree order and confirm it from the server. Until then the checkout is mock.
class PaymentTab extends StatelessWidget {
  const PaymentTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.paid) {
      final last4 = s.phone.length >= 4 ? s.phone.substring(s.phone.length - 4) : s.phone;
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          const TopHead(children: [
            Eyebrow('Payment'),
            SizedBox(height: 6),
            Text('You are enrolled', style: kH2),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              children: [
                Panel(
                  border: C.ok.withValues(alpha: .4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Pill('PAID', C.ok),
                      const SizedBox(height: 10),
                      Text('Full Course · ${inr(s.total)} incl. GST', style: kH2),
                      const SizedBox(height: 4),
                      SubText('Order #CD-$last4-2611'),
                      const SizedBox(height: 10),
                      SubText(
                        'All paid videos and the certificate are unlocked. A GST invoice is sent to ${s.email}.',
                        size: 13,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GoldButton(label: 'Continue learning', onPressed: () => s.goTab(0)),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const TopHead(children: [
          Eyebrow('Payment'),
          SizedBox(height: 6),
          Text('Unlock the full course', style: kH2),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            children: [
              Panel(
                border: C.gold.withValues(alpha: .45),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(color: C.gold, width: 2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          const SubText('Full course', size: 11.5),
                          const SizedBox(height: 2),
                          Text(inr(s.base), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: C.gold)),
                          const SubText('+ GST', size: 11),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(fontSize: 13, color: C.sub),
                          children: [
                            TextSpan(text: 'You pay now: ${inr(s.base)} + GST (${inr(s.gst)}) = '),
                            TextSpan(
                              text: inr(s.total),
                              style: const TextStyle(fontWeight: FontWeight.w700, color: C.text),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CheckLine('✓', 'All paid video lessons in ${s.lang} (change language anytime)'),
                    const CheckLine('✓', 'Videos unlock one after another as you finish them'),
                    const CheckLine('✓', 'Certificate on completion'),
                    const CheckLine('✓', 'Case studies stay free for everyone', bottom: 0),
                    const SizedBox(height: 16),
                    GoldButton(label: 'Pay ${inr(s.total)} securely', onPressed: () => showCheckout(context)),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        _Method('UPI'),
                        SizedBox(width: 8),
                        _Method('Card'),
                        SizedBox(width: 8),
                        _Method('Net banking'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const SubText('Payment is not connected yet (prototype checkout) · No refund once paid',
                  size: 12, align: TextAlign.center),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _Method extends StatelessWidget {
  const _Method(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: C.card,
            border: Border.all(color: C.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.sub)),
        ),
      );
}

Future<void> showCheckout(BuildContext context) => showCdSheet<void>(context, (_) => const _Checkout());

class _Checkout extends StatefulWidget {
  const _Checkout();

  @override
  State<_Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<_Checkout> {
  bool _processing = false;

  /// Mock checkout: waits briefly, then enrols the student through the server's mock route.
  /// The course unlocks only when the server confirms the enrollment.
  Future<void> _pay() async {
    setState(() => _processing = true);
    final s = AppScope.of(context);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await s.mockPay();
      if (!mounted) return;
      s.goTab(1);
      toast(context, 'Payment successful. Course unlocked');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Eyebrow('Checkout'),
        const SizedBox(height: 4),
        const Text('Confirm payment', style: kH2),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            children: [
              _Line('Full Course', inr(s.base)),
              _Line('GST 18%', inr(s.gst), bottom: 8),
              Container(
                padding: const EdgeInsets.only(top: 8),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
                child: Row(
                  children: [
                    const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w700))),
                    Text(inr(s.total), style: const TextStyle(fontWeight: FontWeight.w700, color: C.gold)),
                  ],
                ),
              ),
              _Line('Student', s.name),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SubText(
          'The live app opens your secure payment link here. Prototype: this enrols you without charging.',
          size: 12.5,
        ),
        const SizedBox(height: 16),
        GoldButton(
          label: _processing ? 'Processing…' : 'Pay ${inr(s.total)}',
          onPressed: _processing ? null : _pay,
        ),
        Center(
          child: BackLink('Cancel', onTap: () => Navigator.of(context).pop()),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bottom = 8});

  final String label;
  final String value;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Row(
          children: [
            SubText(label),
            const Spacer(),
            Text(value),
          ],
        ),
      );
}
