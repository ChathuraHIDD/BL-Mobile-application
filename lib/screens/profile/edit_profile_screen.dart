import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: context.read<AuthService>().profile?.displayName ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final p = auth.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SingleChildScrollView(
        child: ResponsiveBody(
          maxWidth: 520,
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: p?.phone ?? AuthService.visibleEmail(auth.user!) ?? '',
                enabled: false,
                decoration: InputDecoration(
                  labelText: auth.isPhoneAccount ? 'Mobile number' : 'Email address',
                  prefixIcon: Icon(auth.isPhoneAccount ? Icons.phone_iphone_rounded : Icons.mail_outline_rounded),
                  helperText: 'Used to sign in. Contact support to change it.',
                ),
              ),
              const SizedBox(height: 28),
              BusyButton(
                label: 'Save changes',
                onPressed: () async {
                  if (!_form.currentState!.validate()) return;
                  try {
                    await auth.updateName(_name.text);
                    if (!context.mounted) return;
                    showSnack(context, 'Profile updated');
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
}
