import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_access_page.dart';
import 'account_controller.dart';
import 'account_design.dart';
import 'account_edit_page.dart';
import 'account_overview.dart';
import 'account_profile.dart';
import 'account_settings_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.controller});
  final AccountController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.authStatus == AuthStatus.initial ||
          controller.authStatus == AuthStatus.restoring) {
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
                  const SizedBox(height: 24),
                  Semantics(
                    liveRegion: true,
                    child: const Text('Memuat akunmu...'),
                  ),
                  const SizedBox(height: 12),
                  const ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                    child: LinearProgressIndicator(
                      semanticsLabel: 'Memeriksa sesi',
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      if (controller.authStatus == AuthStatus.unavailable) {
        return AccountLayout(
          children: [
            const AccountHeading('Akun kamu'),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: ForestHero(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ForestGlass(
                      child: Icon(LucideIcons.wifiOff, color: accountWarning),
                    ),
                    const SizedBox(height: 20),
                    AccountHeading(
                      'Akun belum dapat diverifikasi',
                      subtitle: controller.lastFailure?.uncertain == true
                          ? 'Hasil tindakan belum pasti. Periksa sesi sebelum mengulanginya.'
                          : 'Periksa koneksi internetmu, lalu coba lagi.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AccountAction(
              'Coba lagi',
              onPressed: controller.busy ? null : controller.retrySession,
              icon: LucideIcons.refreshCw,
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
        onSettings: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: accountSettingsRoute),
            builder: (_) =>
                AccountSettingsPage(controller: controller, account: profile),
          ),
        ),
      );
    },
  );

  Future<void> _confirmLogout(
    BuildContext context,
    AccountProfile profile,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (context) => SafeArea(
        top: false,
        child: AccountLayout(
          children: [
            const ForestHero(
              compact: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ForestGlass(
                    child: Icon(LucideIcons.logOut, color: accountWarning),
                  ),
                  SizedBox(height: 16),
                  AccountHeading(
                    'Keluar dari akun?',
                    subtitle: 'Kamu dapat masuk kembali kapan saja.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AccountAction(
              'Keluar',
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 8),
            AccountAction(
              'Batal',
              secondary: true,
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    final current = controller.profile;
    if (context.mounted &&
        confirmed == true &&
        current?.id == profile.id &&
        current?.username == profile.username) {
      await controller.logout();
    }
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}
