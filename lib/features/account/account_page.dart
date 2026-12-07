import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_access_page.dart';
import 'account_controller.dart';
import 'account_design.dart';
import 'account_edit_page.dart';
import 'account_overview.dart';
import 'account_profile.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.controller});
  final AccountController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.authStatus == AuthStatus.initial ||
          controller.authStatus == AuthStatus.restoring) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(semanticsLabel: 'Memuat akun'),
              SizedBox(height: 16),
              Text('Memuat akunmu...'),
            ],
          ),
        );
      }
      if (controller.authStatus == AuthStatus.unavailable) {
        return _AccountLayout(
          title: 'Akun belum dapat diverifikasi',
          subtitle: 'Koneksi terputus. Coba lagi saat koneksi tersedia.',
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.wifi_off_outlined, size: 64),
            if (controller.error != null) _ErrorMessage(controller.error!),
            FilledButton.icon(
              onPressed: controller.busy ? null : controller.retrySession,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        );
      }
      final profile = controller.profile;
      if (profile == null) {
        return AccountLayout(
          children: [
            const AccountHeading('Akun kamu'),
            const SizedBox(height: 16),
            ForestHero(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ForestGlass(
                    child: Icon(LucideIcons.sprout, color: accountSage),
                  ),
                  const SizedBox(height: 30),
                  Semantics(
                    header: true,
                    child: Text(
                      'Langkah kecil,\nberarti bersama.',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.12,
                            letterSpacing: -1,
                          ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Masuk untuk mengelola profil dan melihat poin lingkunganmu.',
                  ),
                ],
              ),
            ),
            if (controller.error != null) ...[
              const SizedBox(height: 16),
              AccountNotice(controller.error!),
            ],
            const SizedBox(height: 20),
            AccountAction(
              'Masuk',
              icon: LucideIcons.logIn,
              onPressed: controller.busy
                  ? null
                  : () => _open(
                      context,
                      AccountAccessPage(
                        controller: controller,
                        mode: AccountAccess.login,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            AccountAction(
              'Daftar akun',
              secondary: true,
              onPressed: controller.busy
                  ? null
                  : () => _open(
                      context,
                      AccountAccessPage(
                        controller: controller,
                        mode: AccountAccess.register,
                      ),
                    ),
            ),
          ],
        );
      }
      return AccountOverview(
        profile: profile,
        controller: controller,
        onEdit: () => _open(
          context,
          AccountEditPage(controller: controller, profile: profile),
        ),
        onLogout: () => _confirmLogout(context, profile),
      );
    },
  );

  Future<void> _confirmLogout(
    BuildContext context,
    AccountProfile profile,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu dapat masuk kembali kapan saja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    final current = controller.profile;
    if (confirmed == true &&
        current?.id == profile.id &&
        current?.username == profile.username) {
      await controller.logout();
    }
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class _AccountLayout extends StatelessWidget {
  const _AccountLayout({
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );
}
