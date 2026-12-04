import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

enum LoginMethod { email, phone }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _cc = TextEditingController(text: AppConfig.defaultCountryCode);
  final _phone = TextEditingController();
  final _password = TextEditingController();
  LoginMethod _method = LoginMethod.email;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    try {
      if (_method == LoginMethod.email) {
        await auth.signInWithEmail(_email.text, _password.text);
      } else {
        final e164 = AuthService.normalizePhone(_cc.text, _phone.text);
        await auth.signInWithPhone(e164, _password.text);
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: ResponsiveBody(
            maxWidth: 460,
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    const Center(child: BrandLogo(width: 250)),
                    const SizedBox(height: 40),
                    Text(
                      'Welcome back',
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sign in to manage your outage alarm.',
                      style: t.bodyMedium,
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
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) =>
                          (v ?? '').isEmpty ? 'Enter your password' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ForgotPasswordScreen(method: _method),
                          ),
                        ),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    BusyButton(label: 'Sign in', onPressed: _submit),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account?"),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SignUpScreen(initial: _method),
                            ),
                          ),
                          child: const Text('Create one'),
                        ),
                      ],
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
