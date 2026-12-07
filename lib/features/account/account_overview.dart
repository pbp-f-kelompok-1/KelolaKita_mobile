import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'account_controller.dart';
import 'account_design.dart';
import 'account_profile.dart';

class AccountOverview extends StatelessWidget {
  const AccountOverview({
    super.key,
    required this.profile,
    required this.controller,
    required this.onEdit,
    required this.onLogout,
    required this.onSettings,
  });
  final AccountProfile profile;
  final AccountController controller;
  final VoidCallback onEdit;
  final VoidCallback onLogout;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final role = switch (profile.role) {
      'manager' => 'Pengelola',
      'partner' => 'Mitra',
      _ => 'Pengguna',
    };
    final progress = switch (controller.operation) {
      AccountOperation.refresh => 'Memuat ulang profil…',
      AccountOperation.update => 'Menyimpan profil…',
      AccountOperation.logout => 'Keluar dari akun…',
      _ => 'Memproses akun…',
    };

    return AccountLayout(
      children: [
        const AccountHeading('Profil saya'),
        const SizedBox(height: 16),
        ForestHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _AccountAvatar(profile),
                  Semantics(
                    label: 'Peran akun: $role',
                    excludeSemantics: true,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          role,
                          style: TextStyle(color: colors.onSecondaryContainer),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  profile.fullName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    letterSpacing: -.7,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '@${profile.username}',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              ForestGlass(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.leaf, color: accountSage, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Poin lingkungan',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.points} poin dampak',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onSecondaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AccountAction(
                'Edit profil',
                icon: LucideIcons.pencil,
                onPressed: controller.busy ? null : onEdit,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const AccountHeading('Informasi pribadi'),
        const SizedBox(height: 12),
        AccountSurface(
          child: Column(
            children: [
              _Detail(LucideIcons.mail, 'Email', profile.email),
              const Divider(height: 24),
              _Detail(LucideIcons.phone, 'Nomor telepon', profile.phoneNumber),
              const Divider(height: 24),
              _Detail(LucideIcons.mapPin, 'Alamat utama', profile.address),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const AccountHeading('Informasi akun'),
        const SizedBox(height: 12),
        AccountSurface(
          child: Column(
            children: [
              _Detail(
                LucideIcons.atSign,
                'Nama pengguna',
                '@${profile.username}',
              ),
              if (DateTime.tryParse(profile.updatedAt)
                  case final DateTime updated) ...[
                const Divider(height: 24),
                _Detail(
                  LucideIcons.calendar,
                  'Profil diperbarui',
                  MaterialLocalizations.of(context)
                      .formatShortDate(updated.toLocal()),
                ),
              ],
            ],
          ),
        ),
        if (controller.error != null) ...[
          const SizedBox(height: 16),
          AccountNotice(controller.error!),
        ],
        if (controller.busy) ...[
          const SizedBox(height: 16),
          LinearProgressIndicator(semanticsLabel: progress),
          const SizedBox(height: 8),
          Text(progress),
        ],
        const SizedBox(height: 16),
        AccountAction(
          'Muat ulang profil',
          icon: LucideIcons.refreshCw,
          secondary: true,
          onPressed: controller.busy ? null : controller.refresh,
        ),
        const SizedBox(height: 10),
        AccountAction(
          'Keluar dari akun',
          icon: LucideIcons.logOut,
          secondary: true,
          onPressed: controller.busy ? null : onLogout,
        ),
        const SizedBox(height: 10),
        AccountAction(
          'Pengaturan akun',
          icon: LucideIcons.settings2,
          secondary: true,
          onPressed: controller.busy ? null : onSettings,
        ),
      ],
    );
  }
}

Uri? accountAvatarUri(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !const {'http', 'https'}.contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar(this.profile);
  final AccountProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uri = accountAvatarUri(profile.avatarUrl);
    final initials = profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final fallback = ColoredBox(
      key: const ValueKey('account-avatar-initials'),
      color: theme.colorScheme.secondaryContainer,
      child: Center(
        child: Text(
          initials.isEmpty ? '•' : initials,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          maxLines: 1,
          overflow: TextOverflow.clip,
        ),
      ),
    );
    return Semantics(
      image: true,
      label: 'Foto profil',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox.square(
          dimension: 64,
          child: uri == null
              ? fallback
              : Image.network(
                  uri.toString(),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  frameBuilder: (_, child, frame, synchronous) =>
                      synchronous || frame != null ? child : fallback,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: accountSage),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(value.isEmpty ? 'Belum diisi' : value),
            ],
          ),
        ),
      ],
    );
  }
}
