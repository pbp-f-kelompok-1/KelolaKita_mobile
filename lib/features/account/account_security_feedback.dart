import 'account_controller.dart';

/// Translate the documented error envelope without displaying raw server text.
class AccountSecurityFeedback {
  AccountSecurityFeedback(AccountController account)
    : fields = {
        for (final field in account.fieldErrors.keys)
          if (_fieldMessage(field, account.fieldErrors[field]!)
              case final text?)
            field: text,
      },
      message = switch (account.lastFailure?.code) {
        'csrf_failed' =>
          'Verifikasi keamanan gagal. Periksa isian lalu kirim kembali.',
        'permission_denied' =>
          'Akun ini tidak memiliki izin untuk tindakan ini.',
        'account_closure_not_allowed' =>
          'Jenis atau izin akun ini tidak mendukung penonaktifan mandiri.',
        'account_closure_blocked' => 'Pengajuan yang masih menunggu atau jadwal hari ini dan setelahnya dapat menghalangi penonaktifan. Tinjau pengajuan dan jadwalmu sebelum mencoba lagi.',
        'validation_error' => 'Periksa isian yang ditandai.',
        _ => 'Permintaan belum berhasil. Silakan coba lagi.',
      };

  final Map<String, String> fields;
  final String message;

  static String? _fieldMessage(String field, List<String> messages) =>
      switch (field) {
        'current_password' => 'Periksa kembali kata sandi saat ini.',
        'new_password_confirmation' =>
          'Konfirmasi tidak cocok dengan kata sandi baru.',
        'new_password' when messages.contains('Choose a different password.') =>
          'Gunakan kata sandi yang berbeda dari kata sandi saat ini.',
        'new_password' =>
          'Kata sandi baru ditolak. Ikuti panduan kata sandi dan coba kembali.',
        'confirm' => 'Centang persetujuan untuk melanjutkan.',
        _ => null,
      };
}
