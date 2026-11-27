import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_current, _next, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Change password')),
        body: SingleChildScrollView(
          child: ResponsiveBody(
            maxWidth: 520,
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 8),
                PasswordField(
                  controller: _current,
                  label: 'Current password',
                  validator: (v) => (v ?? '').isEmpty ? 'Enter your current password' : null,
                ),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _next,
                  label: 'New password',
                  autofillHints: const [AutofillHints.newPassword],
                  validator: validateNewPassword,
                ),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _confirm,
                  label: 'Confirm new password',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  validator: (v) => v != _next.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 28),
                BusyButton(
                  label: 'Update password',
                  onPressed: () async {
                    if (!_form.currentState!.validate()) return;
                    try {
                      await context.read<AuthService>().changePassword(_current.text, _next.text);
                      if (!context.mounted) return;
                      showSnack(context, 'Password updated');
                      Navigator.pop(context);
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), error: true);
                    }
                  },
                ),
              ]),
            ),
          ),
        ),
      );
}
