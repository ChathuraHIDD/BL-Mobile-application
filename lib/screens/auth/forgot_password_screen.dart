import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.method = LoginMethod.email});
  final LoginMethod method;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _cc = TextEditingController(text: AppConfig.defaultCountryCode);
  final _phone = TextEditingController();
  final _password = TextEditingController();
  late LoginMethod _method = widget.method;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final nav = Navigator.of(context);
    try {
      if (_method == LoginMethod.email) {
        await auth.sendPasswordResetEmail(_email.text);
        if (!mounted) return;
        showSnack(
          context,
          'If an account exists, a reset link has been sent to ${_email.text.trim()}.',
        );
        nav.pop();
      } else {
        final e164 = AuthService.normalizePhone(_cc.text, _phone.text);
        await nav.push(
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              phone: e164,
              title: 'Confirm it\'s you',
              onVerified: (cred) async {
                await auth.resetPasswordWithPhone(
                  credential: cred,
                  newPassword: _password.text,
                );
                nav.popUntil((r) => r.isFirst);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    }
  }

  @override
  void dispose() {
    for (final c in [_email, _cc, _phone, _password]) {
      c.dispose();
    }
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
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Reset password',
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  _method == LoginMethod.email
                      ? 'We\'ll email you a secure link to choose a new password.'
                      : 'We\'ll text you a code to confirm it\'s you, then set your new password.',
                ),
                const SizedBox(height: 24),
                if (AppConfig.phoneSignInEnabled)
                  SegmentedButton<LoginMethod>(
                    segments: const [
                      ButtonSegment(
                        value: LoginMethod.email,
                        label: Text('Email'),
                      ),
                      ButtonSegment(
                        value: LoginMethod.phone,
                        label: Text('Phone'),
                      ),
                    ],
                    selected: {_method},
                    onSelectionChanged: (s) =>
                        setState(() => _method = s.first),
                  ),
                const SizedBox(height: 20),
                if (_method == LoginMethod.email)
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                    validator: validateEmail,
                  )
                else ...[
                  PhoneField(countryCode: _cc, number: _phone),
                  const SizedBox(height: 14),
                  PasswordField(
                    controller: _password,
                    label: 'New password',
                    autofillHints: const [AutofillHints.newPassword],
                    validator: validateNewPassword,
                  ),
                ],
                const SizedBox(height: 24),
                BusyButton(
                  label: _method == LoginMethod.email
                      ? 'Send reset link'
                      : 'Send code',
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
