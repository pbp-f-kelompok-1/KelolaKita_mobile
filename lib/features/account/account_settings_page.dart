import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_deactivation_page.dart';
import 'account_design.dart';
import 'account_edit_page.dart';
import 'account_password_page.dart';
import 'account_profile.dart';
import 'account_protected_page.dart';

const accountSettingsRoute = '/account/settings';

class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({
    super.key,
    required this.controller,
    required this.account,
  });

  final AccountController controller;
  final AccountProfile account;

  @override
  Widget build(BuildContext context) => AccountProtectedPage(
    controller: controller,
    account: account,
    title: 'Pengaturan akun',
    content: (context, current, canUseSession) => [
      ForestHero(
        compact: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ForestGlass(
              child: Icon(LucideIcons.settings2, color: accountSage),
            ),
            const SizedBox(height: 16),
            AccountHeading(current.fullName, subtitle: '@${current.username}'),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const AccountHeading('Informasi pribadi'),
      const SizedBox(height: 12),
      AccountSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Email', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(current.email.isEmpty ? 'Belum diisi' : current.email),
            const SizedBox(height: 16),
            AccountAction(
              'Edit profil',
              icon: LucideIcons.pencil,
              secondary: true,
              onPressed: controller.busy
                  ? null
                  : () {
                      if (!canUseSession()) return;
                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => AccountEditPage(
                            controller: controller,
                            profile: current,
                          ),
                        ),
                      );
                    },
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const AccountHeading('Keamanan'),
      const SizedBox(height: 12),
      AccountAction(
        'Ubah kata sandi',
        icon: LucideIcons.keyRound,
        secondary: true,
        onPressed: controller.busy
            ? null
            : () {
                if (!canUseSession()) return;
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => AccountPasswordPage(
                      controller: controller,
                      account: current,
                    ),
                  ),
                );
              },
      ),
      const SizedBox(height: 24),
      const AccountHeading('Pengelolaan akun'),
      const SizedBox(height: 12),
      AccountAction(
        'Nonaktifkan akun',
        icon: LucideIcons.shieldAlert,
        secondary: true,
        onPressed: controller.busy
            ? null
            : () async {
                if (!canUseSession()) return;
                final navigator = Navigator.of(context);
                final deactivated = await navigator.push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AccountDeactivationPage(
                      controller: controller,
                      account: current,
                    ),
                  ),
                );
                if (context.mounted &&
                    deactivated == true &&
                    ModalRoute.isCurrentOf(context) == true &&
                    controller.authStatus == AuthStatus.guest) {
                  navigator.pop();
                }
              },
      ),
    ],
  );
}
