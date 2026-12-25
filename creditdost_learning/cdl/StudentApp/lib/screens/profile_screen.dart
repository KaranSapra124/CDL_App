import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../core/mock_data.dart';
import '../core/theme.dart';
import 'app_scope.dart';
import 'login_screen.dart' show FieldLabel;
import 'sheets.dart';
import 'widgets.dart';

/// My profile, opened from the avatar. Email is the sign-in identity, so it is shown but not
/// editable. State, language and photo are saved to the backend.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _stateName;
  bool _busy = false;
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _initialised = true;
      final st = AppScope.of(context).stateName;
      _stateName = kIndianStates.contains(st) ? st : null;
    }
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) toast(context, success);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() async {
    final s = AppScope.of(context);
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    await _run(() => s.uploadAvatar(bytes, file.name), success: 'Photo updated');
  }

  /// Leaves the profile and jumps to a tab of the app shell.
  void _goTab(int tab) {
    final s = AppScope.of(context);
    Navigator.of(context).pop();
    s.goTab(tab);
  }

  void _logout() {
    final s = AppScope.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    s.logout();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final modules = s.modules.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 0),
              child: Row(
                children: [
                  BackLink('← Back', onTap: () => Navigator.of(context).pop()),
                  const Spacer(),
                  const Text('My profile', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  Center(
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _busy ? null : _pickPhoto,
                      child: Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        clipBehavior: Clip.antiAlias,
                        decoration: const BoxDecoration(gradient: goldGradient, shape: BoxShape.circle),
                        child: s.avatar != null
                            ? Image.memory(Uint8List.fromList(s.avatar!), fit: BoxFit.cover, width: 72, height: 72)
                            : Text(s.initials,
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: C.ink)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: _busy ? null : _pickPhoto,
                      child: const Text('Change photo', style: TextStyle(color: C.gold, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  Center(child: Text(s.name, style: kH2)),
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                      decoration: BoxDecoration(
                        color: C.card,
                        border: Border.all(color: C.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Flexible(child: SubText('Student ID', size: 12)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(s.sid, style: const TextStyle(fontWeight: FontWeight.w700, color: C.gold)),
                          ),
                          const SizedBox(width: 8),
                          FilterChipBtn(
                            label: 'Copy',
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: s.sid));
                              toast(context, 'Student ID copied');
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _KvRow('Mobile', Text(s.phone.isEmpty ? '—' : '+91 ${s.phone}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  _KvRow(
                    'Email',
                    Text(s.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  _KvRow(
                    'Course',
                    s.paid ? const Pill('Enrolled', C.ok) : const Pill('Free demo only', C.gold),
                  ),
                  _KvRow(
                    'Progress',
                    Text('${s.doneCount} of $modules modules', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel('State'),
                  DropdownButtonFormField<String>(
                    initialValue: _stateName,
                    isExpanded: true,
                    dropdownColor: C.card,
                    hint: const Text('Select your state'),
                    items: [for (final st in kIndianStates) DropdownMenuItem(value: st, child: Text(st))],
                    onChanged: (v) => setState(() => _stateName = v),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel('Language'),
                  InkWell(
                    onTap: () => showLanguageSheet(context),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: C.card,
                        border: Border.all(color: C.line, width: 1.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(s.lang),
                          const Spacer(),
                          const Text('Change', style: TextStyle(color: C.gold, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GoldButton(
                    label: _busy ? 'Saving…' : 'Save changes',
                    onPressed: _busy || _stateName == null
                        ? null
                        : () => _run(() => s.updateProfile(stateName: _stateName), success: 'Profile updated'),
                  ),
                  if (s.avatar != null) ...[
                    const SizedBox(height: 8),
                    BackLink('Remove photo', onTap: () => _run(s.removeAvatar, success: 'Photo removed')),
                  ],
                  const SizedBox(height: 8),
                  const SubText(
                    'Your name is printed on the certificate and your mobile number is your login. To change them, raise a support ticket with your Student ID.',
                    size: 12,
                  ),
                  const SizedBox(height: 12),
                  _LinkRow('Payment and invoice', onTap: () => _goTab(1)),
                  _LinkRow('Help and support', onTap: () => _goTab(4)),
                  const SizedBox(height: 20),
                  GoldButton(label: 'Log out', ghost: true, color: C.bad, onPressed: _logout),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  const _KvRow(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [SubText(label), Flexible(child: Align(alignment: Alignment.centerRight, child: value))],
        ),
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(this.label, {required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.rowLine))),
          child: Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
              const Text('›', style: TextStyle(color: C.gold, fontSize: 20)),
            ],
          ),
        ),
      );
}
