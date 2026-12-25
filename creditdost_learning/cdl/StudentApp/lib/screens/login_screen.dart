import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'widgets.dart';

/// Step 1 of 2. The OTP is mocked: any six digits sign the student in.
/// TODO(backend): replace the mock with the WhatsApp OTP send and verify calls.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _mobile = TextEditingController();
  final _otp = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 30;
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _mobile.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  void _sendOtp() {
    AppScope.of(context).sendOtp(_mobile.text);
    setState(() => _otpSent = true);
    _startCountdown();
  }

  /// Mock OTP check. A registered student with a complete profile goes to the home page, a
  /// registered student with a missing profile fills it in, and a new number creates an account.
  Future<void> _verify() async {
    _timer?.cancel();
    final s = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await s.verifyMobile(_mobile.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            BackLink('← Back', onTap: () => s.go(AppScreen.welcome)),
            const SizedBox(height: 8),
            const StepBars(step: 1),
            const SizedBox(height: 14),
            const Eyebrow('Step 1 of 2'),
            const SizedBox(height: 6),
            Text(_otpSent ? 'Enter the OTP' : 'Login with your mobile number', style: kH1),
            const SizedBox(height: 8),
            SubText(_otpSent ? 'We sent a 6-digit OTP to verify your number.' : 'We will send a 6-digit OTP to verify your number.'),
            const SizedBox(height: 24),
            if (!_otpSent) ..._mobileStage() else ..._otpStage(),
            const SizedBox(height: 26),
            const SubText('By continuing you agree to the Terms of Service and Privacy Policy.', size: 11.5),
          ],
        ),
      ),
    );
  }

  List<Widget> _mobileStage() {
    final ready = _mobile.text.length == 10;
    return [
      const FieldLabel('Mobile number'),
      Row(
        children: [
          Container(
            width: 72,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: C.card,
              border: Border.all(color: C.line, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('+91', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: '10-digit number', counterText: ''),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      GoldButton(label: 'Send OTP', onPressed: ready ? _sendOtp : null),
    ];
  }

  List<Widget> _otpStage() {
    final ready = _otp.text.length == 6;
    return [
      FieldLabel('Enter OTP sent to +91 ${_mobile.text}'),
      TextField(
        controller: _otp,
        keyboardType: TextInputType.number,
        maxLength: 6,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 22, letterSpacing: 10, fontWeight: FontWeight.w700),
        decoration: const InputDecoration(hintText: '······', counterText: ''),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          InkWell(
            onTap: _secondsLeft <= 0 ? _sendOtp : null,
            child: Text(
              _secondsLeft > 0 ? 'Resend OTP in ${_secondsLeft}s' : 'Resend OTP',
              style: TextStyle(fontSize: 12.5, color: _secondsLeft > 0 ? C.sub : C.gold, fontWeight: FontWeight.w600),
            ),
          ),
          const Expanded(
            child: Text(' · Prototype: any 6 digits work', style: TextStyle(fontSize: 12.5, color: C.sub)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (_error != null) ...[
        Text(_error!, style: const TextStyle(color: C.bad, fontSize: 13)),
        const SizedBox(height: 12),
      ],
      GoldButton(
        label: _busy ? 'Checking…' : 'Verify and continue',
        onPressed: ready && !_busy ? _verify : null,
      ),
      BackLink(
        'Change number',
        onTap: () {
          _timer?.cancel();
          _otp.clear();
          setState(() => _otpSent = false);
        },
      ),
    ];
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.sub)),
      );
}

/// Two-segment progress bar for the two onboarding steps (step = segments filled).
class StepBars extends StatelessWidget {
  const StepBars({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 1; i <= 2; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i == 1 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i <= step ? C.gold : C.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      );
}
