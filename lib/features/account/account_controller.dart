import 'dart:async';

import 'package:flutter/foundation.dart';

import 'account_api.dart';
import 'account_profile.dart';

enum AuthStatus {
  initial,
  restoring,
  guest,
  authenticated,
  unavailable,
  expired,
}

enum AccountOperation {
  idle,
  restore,
  login,
  register,
  refresh,
  update,
  logout,
  changePassword,
  deactivate,
}

/// Read-only view for modules that deliberately share the ordinary-user login.
abstract interface class AuthenticationStateView implements Listenable {
  AuthStatus get authStatus;
  AccountProfile? get profile;
  bool get hasVerifiedSession;
  bool get sessionMayExist;
  AccountOperation get operation;
}

class AccountController extends ChangeNotifier
    implements AuthenticationStateView {
  AccountController(this.api) {
    api.transport.onSessionExpired = _onSessionExpired;
  }

  final AccountApi api;
  AuthStatus _status = AuthStatus.initial;
  AccountOperation _operation = AccountOperation.idle;
  AccountProfile? _verifiedAccount;
  AccountException? lastFailure;
  String? error;
  Future<bool>? _restorePending;
  int _epoch = 0;
  bool _disposed = false;

  @override
  AuthStatus get authStatus => _status;
  @override
  AccountOperation get operation => _operation;
  @override
  AccountProfile? get profile =>
      _status == AuthStatus.authenticated ? _verifiedAccount : null;
  @override
  bool get hasVerifiedSession => profile != null;
  @override
  bool get sessionMayExist =>
      _status == AuthStatus.authenticated ||
      _status == AuthStatus.unavailable ||
      _status == AuthStatus.restoring;
  bool get initialized =>
      _status != AuthStatus.initial && _status != AuthStatus.restoring;
  bool get busy => _operation != AccountOperation.idle;
  Map<String, List<String>> get fieldErrors =>
      lastFailure?.fieldErrors ?? const {};

  Future<bool> initialize() {
    if (_disposed) return Future.value(false);
    if (_restorePending != null) return _restorePending!;
    if (_status == AuthStatus.authenticated) return Future.value(true);
    if (_operation != AccountOperation.idle) return Future.value(false);
    final ticket = ++_epoch;
    _status = AuthStatus.restoring;
    _operation = AccountOperation.restore;
    error = null;
    lastFailure = null;
    _notify();
    final pending = _restore(ticket);
    _restorePending = pending;
    pending.whenComplete(() {
      if (identical(_restorePending, pending)) _restorePending = null;
    });
    return pending;
  }

  Future<bool> retrySession() =>
      _status == AuthStatus.authenticated ? refresh() : initialize();

  Future<bool> _restore(int ticket) async {
    try {
      final account = await api.restore();
      if (!_current(ticket)) return false;
      if (account == null) {
        _verifiedAccount = null;
        _status = AuthStatus.guest;
      } else {
        _setAuthenticated(account);
      }
      return true;
    } on AccountException catch (failure) {
      if (!_current(ticket)) return false;
      await _handleFailure(failure, ticket);
      return false;
    } catch (_) {
      if (!_current(ticket)) return false;
      _setUnavailable(
        'Akun belum dapat diverifikasi. Coba lagi saat koneksi tersedia.',
      );
      return false;
    } finally {
      if (_current(ticket)) {
        _operation = AccountOperation.idle;
        _notify();
      }
    }
  }

  Future<bool> login(
    String username,
    String password, {
    bool rememberMe = true,
  }) {
    if (_status == AuthStatus.authenticated) {
      error = 'Keluar dari akun saat ini sebelum masuk ke akun lain.';
      _notify();
      return Future.value(false);
    }
    AccountProfile? account;
    return _run(AccountOperation.login, () async {
      account = await api.login(username, password, rememberMe: rememberMe);
    }, () => _setAuthenticated(account!));
  }

  Future<bool> register(Map<String, String> fields) {
    if (_status == AuthStatus.authenticated) {
      error = 'Keluar dari akun saat ini sebelum membuat akun lain.';
      _notify();
      return Future.value(false);
    }
    AccountProfile? account;
    return _run(AccountOperation.register, () async {
      account = await api.register(fields);
    }, () => _setAuthenticated(account!));
  }

  Future<bool> refresh() {
    AccountProfile? account;
    return _run(AccountOperation.refresh, () async {
      account = await api.profile();
    }, () => _setAuthenticated(account!));
  }

  Future<bool> update(Map<String, String> fields) {
    AccountProfile? account;
    return _run(AccountOperation.update, () async {
      account = await api.updateProfile(fields);
    }, () => _setAuthenticated(account!));
  }

  Future<bool> logout() => _run(AccountOperation.logout, api.logout, _setGuest);

  Future<bool> changePassword(
    String currentPassword,
    String newPassword,
    String confirmation,
  ) {
    if (_status != AuthStatus.authenticated) return Future.value(false);
    return _run(
      AccountOperation.changePassword,
      () => api.changePassword(currentPassword, newPassword, confirmation),
      () {}, // Confirmed 204 keeps the verified account.
    );
  }

  Future<bool> deactivate(String currentPassword, {required bool confirmed}) {
    if (_status != AuthStatus.authenticated || !confirmed) {
      return Future.value(false);
    }
    return _run(
      AccountOperation.deactivate,
      () => api.deactivate(currentPassword, confirmed: confirmed),
      _setGuest,
    );
  }

  Future<bool> _run(
    AccountOperation kind,
    Future<void> Function() action,
    void Function() onSuccess,
  ) async {
    if (_disposed) {
      return false;
    }
    if (_operation != AccountOperation.idle &&
        _operation != AccountOperation.restore) {
      return false;
    }
    final ticket = ++_epoch; // A new action supersedes an in-flight restore.
    _operation = kind;
    error = null;
    lastFailure = null;
    _notify();
    try {
      await action();
      if (!_current(ticket)) return false;
      onSuccess();
      return true;
    } on AccountException catch (failure) {
      if (!_current(ticket)) return false;
      if (failure.code == 'already_authenticated' &&
          (kind == AccountOperation.login ||
              kind == AccountOperation.register)) {
        return await _reconcileExistingSession(ticket, failure);
      }
      await _handleFailure(failure, ticket);
      return false;
    } catch (_) {
      if (!_current(ticket)) return false;
      _setUnavailable(
        'Permintaan akun belum dapat dipastikan. Periksa koneksi dan coba verifikasi sesi.',
      );
      return false;
    } finally {
      if (_current(ticket)) {
        _operation = AccountOperation.idle;
        _notify();
      }
    }
  }

  Future<bool> _reconcileExistingSession(
    int ticket,
    AccountException conflict,
  ) async {
    try {
      final account = await api.profile();
      if (!_current(ticket)) return false;
      _setAuthenticated(account);
      lastFailure = conflict;
      error =
          'Sesi ${account.username} sudah aktif. Keluar terlebih dahulu untuk berganti akun.';
    } on AccountException catch (failure) {
      if (_current(ticket)) {
        await _handleFailure(failure, ticket);
      }
    } catch (_) {
      if (_current(ticket)) {
        _setUnavailable('Sesi yang aktif belum dapat diverifikasi. Coba lagi.');
      }
    }
    return false;
  }

  Future<void> _handleFailure(AccountException failure, int ticket) async {
    if (!_current(ticket)) return;
    lastFailure = failure;
    if (failure.expired) {
      _verifiedAccount = null;
      _status = AuthStatus.expired;
      error = 'Sesi telah berakhir. Masuk kembali untuk melanjutkan.';
      try {
        await api.clearSession();
      } catch (_) {
        if (_current(ticket)) {
          error =
              'Sesi berakhir, tetapi penyimpanan sesi belum dapat dibersihkan.';
        }
      }
      return;
    }
    if (failure.uncertain ||
        failure.statusCode == null ||
        failure.code == 'malformed_response' ||
        failure.statusCode! >= 500) {
      _setUnavailable(
        failure.uncertain
            ? 'Hasil tindakan belum dapat dipastikan. Periksa sesi sebelum mencoba lagi.'
            : 'Akun belum dapat diverifikasi. Coba lagi saat koneksi tersedia.',
      );
      lastFailure = failure;
      return;
    }
    if (failure.code == 'csrf_failed') {
      error = 'Token keamanan tidak valid. Coba lagi.';
    } else if (failure.code == 'permission_denied' ||
        failure.code == 'account_closure_not_allowed') {
      error = 'Kamu tidak memiliki akses untuk tindakan ini.';
    } else if (failure.code == 'account_closure_blocked') {
      error = 'Penonaktifan diblokir. Tinjau pengajuan dan jadwalmu.';
    } else if (_operation == AccountOperation.changePassword ||
        _operation == AccountOperation.deactivate) {
      error = 'Perubahan keamanan akun belum berhasil.';
    } else {
      error = failure.message;
    }
    if (_status == AuthStatus.restoring) _status = AuthStatus.guest;
  }

  void _onSessionExpired() {
    if (_disposed ||
        _status == AuthStatus.expired ||
        _operation == AccountOperation.login ||
        _operation == AccountOperation.register) {
      return;
    }
    ++_epoch;
    _verifiedAccount = null;
    _status = AuthStatus.expired;
    _operation = AccountOperation.idle;
    error = 'Sesi telah berakhir. Masuk kembali untuk melanjutkan.';
    lastFailure = const AccountException(
      'Authentication required.',
      code: 'authentication_required',
      expired: true,
    );
    _notify();
    unawaited(api.clearSession().catchError((Object _) {}));
  }

  void _setAuthenticated(AccountProfile account) {
    _verifiedAccount = account;
    _status = AuthStatus.authenticated;
    error = null;
    lastFailure = null;
  }

  void _setGuest() {
    _verifiedAccount = null;
    _status = AuthStatus.guest;
    error = null;
    lastFailure = null;
  }

  void _setUnavailable(String message) {
    _verifiedAccount = null;
    _status = AuthStatus.unavailable;
    error = message;
  }

  bool _current(int ticket) => !_disposed && ticket == _epoch;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    ++_epoch;
    if (api.transport.onSessionExpired == _onSessionExpired) {
      api.transport.onSessionExpired = null;
    }
    api.close();
    super.dispose();
  }
}
