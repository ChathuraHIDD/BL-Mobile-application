import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.initial = LoginMethod.email});
  final LoginMethod initial;
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _cc = TextEditingController(text: AppConfig.defaultCountryCode);
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late LoginMethod _method = widget.initial;
  bool _agreed = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agreed) {
      showSnack(
        context,
        'Please accept the Terms and Privacy Policy.',
        error: true,
      );
      return;
    }
    final auth = context.read<AuthService>();
    final nav = Navigator.of(context);
    try {
      if (_method == LoginMethod.email) {
        await auth.signUpWithEmail(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
        nav.popUntil((r) => r.isFirst);
      } else {
        final e164 = AuthService.normalizePhone(_cc.text, _phone.text);
        if (!AuthService.isValidE164(e164)) {
          showSnack(
            context,
            'Please check the phone number and country code.',
            error: true,
          );
          return;
        }
        await nav.push(
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              phone: e164,
              onVerified: (cred) async {
                await auth.completePhoneSignUp(
                  name: _name.text,
                  e164: e164,
                  password: _password.text,
                  credential: cred,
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
    for (final c in [_name, _email, _cc, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 32),
          child: ResponsiveBody(
            maxWidth: 460,
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create your account',
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Get instant, loud alerts the moment grid power fails.',
                    ),
                    const SizedBox(height: 24),
                    if (AppConfig.phoneSignInEnabled)
                      SegmentedButton<LoginMethod>(
                        segments: const [
                          ButtonSegment(
                            value: LoginMethod.email,
                            label: Text('Email'),
                            icon: Icon(Icons.alternate_email),
                          ),
                          ButtonSegment(
                            value: LoginMethod.phone,
                            label: Text('Phone'),
                            icon: Icon(Icons.phone_iphone_rounded),
                          ),
                        ],
                        selected: {_method},
                        onSelectionChanged: (s) =>
                            setState(() => _method = s.first),
                      ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v ?? '').trim().length < 2
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    if (_method == LoginMethod.email)
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                        validator: validateEmail,
                      )
                    else
                      PhoneField(countryCode: _cc, number: _phone),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _password,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: validateNewPassword,
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _confirm,
                      label: 'Confirm password',
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      validator: (v) =>
                          v != _password.text ? 'Passwords do not match' : null,
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: _agreed,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (v) => setState(() => _agreed = v ?? false),
                      title: Wrap(
                        children: [
                          const Text('I agree to the '),
                          GestureDetector(
                            onTap: () =>
                                launchUrl(Uri.parse(AppConfig.termsUrl)),
                            child: const Text(
                              'Terms',
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          const Text(' and '),
                          GestureDetector(
                            onTap: () => launchUrl(
                              Uri.parse(AppConfig.privacyPolicyUrl),
                            ),
                            child: const Text(
                              'Privacy Policy',
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    BusyButton(
                      label: _method == LoginMethod.email
                          ? 'Create account'
                          : 'Send verification code',
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
