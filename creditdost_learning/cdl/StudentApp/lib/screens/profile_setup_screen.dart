import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/mock_data.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'login_screen.dart';
import 'widgets.dart';

/// Profile form after the OTP step. A new number creates the account (email and password are
/// what the backend signs in with). A registered student with an incomplete profile only fills in
/// the name, state and language.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _stateName;
  String _langCode = 'en';
  String? _nameErr;
  String? _emailErr;
  String? _passwordErr;
  String? _stateErr;
  String? _formErr;
  bool _saving = false;
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final s = AppScope.of(context);
    if (s.existingAccount) {
      _name.text = s.name;
      final st = s.stateName;
      _stateName = kIndianStates.contains(st) ? st : null;
      _langCode = s.langCode;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = AppScope.of(context);
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final nameOk = RegExp(r"^[A-Za-z][A-Za-z .'-]{1,59}$").hasMatch(name);
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    final passwordOk = password.length >= 12 && password.length <= 72;
    final needsAccount = !s.existingAccount;
    setState(() {
      _nameErr = nameOk ? null : 'Enter your full name using letters only';
      _emailErr = !needsAccount || emailOk ? null : 'Enter a valid email address';
      _passwordErr = !needsAccount || passwordOk ? null : 'Use 12 to 72 characters';
      _stateErr = _stateName == null ? 'Please select your state' : null;
      _formErr = null;
    });
    if (!nameOk || _stateName == null || (needsAccount && (!emailOk || !passwordOk))) return;

    setState(() => _saving = true);
    try {
      if (needsAccount) {
        await s.completeSignUp(
          name: name,
          email: email,
          password: password,
          stateName: _stateName!,
          langCode: _langCode,
        );
      } else {
        await s.completeExistingProfile(name: name, stateName: _stateName!, langCode: _langCode);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _formErr = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final needsAccount = !s.existingAccount;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            const StepBars(step: 2),
            const SizedBox(height: 14),
            const Eyebrow('Step 2 of 2'),
            const SizedBox(height: 6),
            Text(needsAccount ? 'Create your account' : 'Complete your profile', style: kH1),
            const SizedBox(height: 8),
            const SubText('This is used on your certificate and to show videos in your language.'),
            const SizedBox(height: 22),
            const FieldLabel('Full name (as on certificate)'),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: 'e.g. Priya Sharma', errorText: _nameErr),
            ),
            if (needsAccount) ...[
              const SizedBox(height: 16),
              const FieldLabel('Email ID'),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(hintText: 'you@example.com', errorText: _emailErr),
              ),
              const SizedBox(height: 16),
              const FieldLabel('Create password'),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(hintText: 'At least 12 characters', errorText: _passwordErr),
              ),
            ],
            const SizedBox(height: 16),
            const FieldLabel('Mobile number'),
            Container(
              height: 50,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: C.card,
                border: Border.all(color: C.line, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('+91 ${s.phone}', style: const TextStyle(color: C.sub, fontSize: 15)),
            ),
            const SizedBox(height: 4),
            const SubText('Verified at login', size: 11.5),
            const SizedBox(height: 16),
            const FieldLabel('State'),
            DropdownButtonFormField<String>(
              initialValue: _stateName,
              isExpanded: true,
              dropdownColor: C.card,
              hint: const Text('Select your state'),
              decoration: InputDecoration(errorText: _stateErr),
              items: [for (final st in kIndianStates) DropdownMenuItem(value: st, child: Text(st))],
              onChanged: (v) => setState(() => _stateName = v),
            ),
            const SizedBox(height: 16),
            const FieldLabel('Preferred language'),
            DropdownButtonFormField<String>(
              initialValue: _langCode,
              isExpanded: true,
              dropdownColor: C.card,
              items: [for (final l in kLanguageChoices) DropdownMenuItem(value: l.$1, child: Text(l.$2))],
              onChanged: (v) => setState(() => _langCode = v ?? _langCode),
            ),
            const SizedBox(height: 22),
            if (_formErr != null) ...[
              Text(_formErr!, style: const TextStyle(color: C.bad, fontSize: 13)),
              const SizedBox(height: 12),
            ],
            GoldButton(label: _saving ? 'Saving…' : 'Save and continue', onPressed: _saving ? null : _save),
          ],
        ),
      ),
    );
  }
}
