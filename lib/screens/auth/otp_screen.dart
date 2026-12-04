import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';

/// Sends an SMS code to [phone] and calls [onVerified] with the credential.
class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.phone,
    required this.onVerified,
    this.title = 'Verify your number',
  });
  final String phone;
  final String title;
  final Future<void> Function(PhoneAuthCredential credential) onVerified;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  int _secondsLeft = 0;
  Timer? _timer;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _send();
  }

  void _send() {
    setState(() => _secondsLeft = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _secondsLeft = (_secondsLeft - 1).clamp(0, 60));
      if (_secondsLeft == 0) t.cancel();
    });
    context.read<AuthService>().sendPhoneCode(
      e164: widget.phone,
      resendToken: _resendToken,
      onCodeSent: (id, token) {
        if (!mounted) return;
        setState(() {
          _verificationId = id;
          _resendToken = token;
        });
        showSnack(context, 'Code sent to ${widget.phone}');
      },
      onAutoVerified: _complete,
      onError: (m) {
        if (mounted) showSnack(context, m, error: true);
      },
    );
  }

  Future<void> _complete(PhoneAuthCredential cred) async {
    if (_completing) return;
    _completing = true;
    try {
      await widget.onVerified(cred);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    } finally {
      _completing = false;
    }
  }

  Future<void> _submit() async {
    if (_verificationId == null) {
      showSnack(context, 'Please wait for the code to arrive.');
      return;
    }
    if (_code.text.trim().length < 6) {
      showSnack(context, 'Enter the 6-digit code.', error: true);
      return;
    }
    await _complete(
      AuthService.credentialFromCode(_verificationId!, _code.text),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        child: ResponsiveBody(
          maxWidth: 460,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text('Enter the 6-digit code we sent by SMS to ${widget.phone}.'),
              const SizedBox(height: 28),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                style: t.headlineMedium?.copyWith(
                  letterSpacing: 12,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: '••••••',
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              BusyButton(label: 'Verify', onPressed: _submit),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _secondsLeft > 0 ? null : _send,
                child: Text(
                  _secondsLeft > 0
                      ? 'Resend code in ${_secondsLeft}s'
                      : 'Resend code',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
