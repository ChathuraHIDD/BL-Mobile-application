import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('The outage alarm keeps working on this phone after you log out. '
            'New alerts will be added to your history when you sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true && context.mounted) await context.read<AuthService>().signOut();
  }

  Future<void> _delete(BuildContext context) async {
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('This permanently deletes your account and alert history. This cannot be undone.'),
          const SizedBox(height: 16),
          TextField(
            controller: pw,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm with your password'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await context.read<AuthService>().deleteAccount(pw.text);
    } catch (e) {
      if (context.mounted) showSnack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final p = auth.profile;
    final u = auth.user!;
    final email = AuthService.visibleEmail(u);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        ResponsiveBody(
          maxWidth: 720,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: const BoxDecoration(gradient: Brand.sunGradient, shape: BoxShape.circle),
                child: Text(p?.initials ?? 'BL',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 14),
            Text(p?.displayName.isNotEmpty == true ? p!.displayName : 'BatteryLab user',
                textAlign: TextAlign.center, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(p?.phone ?? email ?? '', textAlign: TextAlign.center),
            if (p?.createdAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Member since ${DateFormat('MMMM yyyy').format(p!.createdAt!)}',
                    textAlign: TextAlign.center, style: t.bodySmall),
              ),
            if (email != null && !u.emailVerified) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.mark_email_unread_outlined, color: Brand.orange),
                  title: const Text('Verify your email'),
                  subtitle: const Text('Helps you recover your account.'),
                  trailing: TextButton(
                    onPressed: () async {
                      try {
                        await auth.sendVerificationEmail();
                        if (context.mounted) showSnack(context, 'Verification email sent to $email');
                      } catch (e) {
                        if (context.mounted) showSnack(context, e.toString(), error: true);
                      }
                    },
                    child: const Text('Send'),
                  ),
                ),
              ),
            ],
            const SectionTitle('Account'),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit profile'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.password_rounded),
                  title: const Text('Change password'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
              onPressed: () => _logout(context),
            ),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Brand.red),
              onPressed: () => _delete(context),
              child: const Text('Delete account'),
            ),
          ]),
        ),
      ]),
    );
  }
}
