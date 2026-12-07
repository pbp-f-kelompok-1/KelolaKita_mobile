import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';

const alice = AccountProfile(
  username: 'alice',
  firstName: 'Alice',
  lastName: 'A',
  email: 'alice@example.com',
);
const bob = AccountProfile(
  username: 'bob',
  firstName: 'Bob',
  lastName: 'B',
  email: 'bob@example.com',
);

class LifecycleApi extends AccountApi {
  Completer<AccountProfile?>? pendingRestore;
  Completer<AccountProfile>? pendingLogin;
  AccountProfile? nextRestore;
  AccountException? restoreFailure;
  AccountException? profileFailure;
  AccountException? securityFailure;
  Completer<void>? pendingSecurity;
  int restoreCalls = 0;
  int loginCalls = 0;
  int logoutCalls = 0;
  int cleared = 0;
  int passwordCalls = 0;
  int deactivateCalls = 0;

  @override
  Future<AccountProfile?> restore() async {
    restoreCalls++;
    if (pendingRestore != null) return pendingRestore!.future;
    if (restoreFailure != null) throw restoreFailure!;
    return nextRestore;
  }

  @override
  Future<AccountProfile> login(
    String username,
    String password, {
    bool rememberMe = true,
  }) async {
    loginCalls++;
    return pendingLogin!.future;
  }

  @override
  Future<AccountProfile> profile({bool notifySessionExpired = true}) async {
    if (profileFailure != null) throw profileFailure!;
    return nextRestore ?? alice;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }

  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
    String confirmation,
  ) async {
    passwordCalls++;
    if (pendingSecurity != null) await pendingSecurity!.future;
    if (securityFailure != null) throw securityFailure!;
  }

  @override
  Future<void> deactivate(
    String currentPassword, {
    required bool confirmed,
  }) async {
    deactivateCalls++;
    if (pendingSecurity != null) await pendingSecurity!.future;
    if (securityFailure != null) throw securityFailure!;
    await clearSession();
  }

  @override
  Future<void> clearSession() async {
    cleared++;
  }
}

void main() {
  test('initial, guest, restored and read-only view states', () async {
    final api = LifecycleApi();
    final controller = AccountController(api);
    final AuthenticationStateView view = controller;
    expect(view.authStatus, AuthStatus.initial);
    expect(view.profile, isNull);
    expect(await controller.initialize(), isTrue);
    expect(view.authStatus, AuthStatus.guest);
    expect(view.sessionMayExist, isFalse);
    api.nextRestore = alice;
    expect(await controller.retrySession(), isTrue);
    expect(view.authStatus, AuthStatus.authenticated);
    expect(view.profile, alice);
    expect(view.hasVerifiedSession, isTrue);
    controller.dispose();
  });

  test(
    'restore is deduplicated and late restore cannot replace login',
    () async {
      final api = LifecycleApi()
        ..pendingRestore = Completer<AccountProfile?>()
        ..pendingLogin = Completer<AccountProfile>();
      final controller = AccountController(api);
      final first = controller.initialize();
      final second = controller.initialize();
      expect(api.restoreCalls, 1);
      expect(controller.authStatus, AuthStatus.restoring);
      final login = controller.login('bob', 'password');
      api.pendingLogin!.complete(bob);
      expect(await login, isTrue);
      api.pendingRestore!.complete(alice);
      expect(await first, isFalse);
      expect(await second, isFalse);
      expect(controller.profile, bob);
      controller.dispose();
    },
  );

  test('offline restore is unverified and successful retry recovers', () async {
    final api = LifecycleApi()
      ..restoreFailure = const AccountException('Offline');
    final controller = AccountController(api);
    expect(await controller.initialize(), isFalse);
    expect(controller.authStatus, AuthStatus.unavailable);
    expect(controller.profile, isNull);
    expect(controller.sessionMayExist, isTrue);
    expect(api.cleared, 0);
    api.restoreFailure = null;
    api.nextRestore = alice;
    expect(await controller.retrySession(), isTrue);
    expect(controller.profile, alice);
    controller.dispose();
  });

  test(
    'expired restore clears credentials, malformed restore remains recoverable',
    () async {
      final api = LifecycleApi()
        ..restoreFailure = const AccountException('Expired', expired: true);
      final controller = AccountController(api);
      expect(await controller.initialize(), isFalse);
      expect(controller.authStatus, AuthStatus.expired);
      expect(api.cleared, 1);
      api.restoreFailure = const AccountException(
        'Bad response',
        code: 'malformed_response',
      );
      expect(await controller.retrySession(), isFalse);
      expect(controller.authStatus, AuthStatus.unavailable);
      expect(api.cleared, 1);
      controller.dispose();
    },
  );

  test(
    'dispose ignores late restore and emits no further notifications',
    () async {
      final api = LifecycleApi()..pendingRestore = Completer<AccountProfile?>();
      final controller = AccountController(api);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final restore = controller.initialize();
      controller.dispose();
      api.pendingRestore!.complete(alice);
      expect(await restore, isFalse);
      expect(notifications, 1);
      expect(controller.profile, isNull);
    },
  );

  test(
    'confirmed password change retains identity, deactivation clears it',
    () async {
      final api = LifecycleApi()..nextRestore = alice;
      final controller = AccountController(api);
      await controller.initialize();
      expect(await controller.changePassword('old', 'new', 'new'), isTrue);
      expect(controller.profile, alice);
      expect(api.passwordCalls, 1);
      expect(await controller.deactivate('old', confirmed: true), isTrue);
      expect(controller.authStatus, AuthStatus.guest);
      expect(api.deactivateCalls, 1);
      expect(api.cleared, 1);
      controller.dispose();
    },
  );

  test(
    'validation and CSRF failures preserve identity and structured errors',
    () async {
      final api = LifecycleApi()..nextRestore = alice;
      final controller = AccountController(api);
      await controller.initialize();
      api.securityFailure = const AccountException(
        'Invalid',
        code: 'validation_error',
        statusCode: 400,
        fieldErrors: {
          'current_password': ['Incorrect'],
        },
      );
      expect(await controller.changePassword('bad', 'new', 'new'), isFalse);
      expect(controller.fieldErrors['current_password'], ['Incorrect']);
      expect(controller.profile, alice);
      api.securityFailure = const AccountException(
        'CSRF',
        code: 'csrf_failed',
        statusCode: 403,
      );
      expect(await controller.deactivate('old', confirmed: true), isFalse);
      expect(controller.authStatus, AuthStatus.authenticated);
      expect(api.cleared, 0);
      controller.dispose();
    },
  );

  test(
    'uncertain security write hides verification without claiming success',
    () async {
      final api = LifecycleApi()..nextRestore = alice;
      final controller = AccountController(api);
      await controller.initialize();
      api.securityFailure = const AccountException('Timeout', uncertain: true);
      expect(await controller.changePassword('old', 'new', 'new'), isFalse);
      expect(controller.authStatus, AuthStatus.unavailable);
      expect(controller.profile, isNull);
      expect(api.cleared, 0);
      controller.dispose();
    },
  );

  test('security operation blocks duplicate submissions and logout', () async {
    final api = LifecycleApi()
      ..nextRestore = alice
      ..pendingSecurity = Completer<void>();
    final controller = AccountController(api);
    await controller.initialize();
    final change = controller.changePassword('old', 'new', 'new');
    expect(controller.operation, AccountOperation.changePassword);
    expect(await controller.changePassword('old', 'new', 'new'), isFalse);
    expect(await controller.deactivate('old', confirmed: true), isFalse);
    expect(await controller.logout(), isFalse);
    expect(api.passwordCalls, 1);
    expect(api.deactivateCalls, 0);
    expect(api.logoutCalls, 0);
    api.pendingSecurity!.complete();
    expect(await change, isTrue);
    expect(controller.profile, alice);
    controller.dispose();
  });

  test('deactivation requires explicit confirmation before API call', () async {
    final api = LifecycleApi()..nextRestore = alice;
    final controller = AccountController(api);
    await controller.initialize();
    expect(await controller.deactivate('old', confirmed: false), isFalse);
    expect(api.deactivateCalls, 0);
    expect(controller.profile, alice);
    controller.dispose();
  });

  test(
    'already authenticated reconciles server identity without switching',
    () async {
      final api = LifecycleApi()
        ..pendingLogin = Completer<AccountProfile>()
        ..nextRestore = alice;
      final controller = AccountController(api);
      await controller.initialize();
      await controller.logout();
      final login = controller.login('bob', 'password');
      api.pendingLogin!.completeError(
        const AccountException(
          'Already signed in',
          code: 'already_authenticated',
          statusCode: 409,
        ),
      );
      expect(await login, isFalse);
      expect(controller.authStatus, AuthStatus.authenticated);
      expect(controller.profile, alice);
      expect(controller.error, contains('alice'));
      controller.dispose();
    },
  );
}
