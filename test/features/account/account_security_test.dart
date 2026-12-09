import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/account/account_settings_page.dart';
import 'package:kelolakita_mobile/main.dart';

import 'account_page_test.dart' show FakeAccountApi, user;

const _blocked = AccountException(
  'Blocked',
  code: 'account_closure_blocked',
  statusCode: 409,
);
const _wrongPassword = AccountException(
  'Rejected',
  code: 'validation_error',
  statusCode: 400,
  fieldErrors: {
    'current_password': ['Current password is incorrect.'],
  },
);
const _timeout = AccountException('Timeout', uncertain: true);

class _SecurityApi extends FakeAccountApi {
  Object? failure;
  Completer<void>? pending;
  List<String>? passwordArguments;
  String? deactivationPassword;
  bool? confirmation;
  int calls = 0;

  Future<void> _complete() async {
    calls++;
    if (pending case final request?) await request.future;
    if (failure case final error?) throw error;
  }

  @override
  Future<void> changePassword(String current, String next, String confirm) {
    passwordArguments = [current, next, confirm];
    return _complete();
  }

  @override
  Future<void> deactivate(
    String currentPassword, {
    required bool confirmed,
  }) async {
    deactivationPassword = currentPassword;
    confirmation = confirmed;
    await _complete();
    current = null;
  }

  @override
  Future<void> clearSession() async {}
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _action(String text) => find.widgetWithText(FilledButton, text);
Finder _field(String name) => find.byKey(ValueKey(name));

Future<void> _enter(WidgetTester tester, String name, String value) async {
  final field = _field(name);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<AccountController> _open(
  WidgetTester tester,
  _SecurityApi api, [
  String? screen,
]) async {
  final account = AccountController(api..current = user);
  addTearDown(account.dispose);
  await tester.pumpWidget(KelolaKitaApp(accountController: account));
  await tester.pumpAndSettle();
  await _tap(tester, find.byTooltip('Profil'));
  await _tap(tester, find.text('Pengaturan akun'));
  if (screen != null) await _tap(tester, find.text(screen));
  return account;
}

Future<void> _passwordDraft(
  WidgetTester tester, {
  String confirmation = ' synthetic-new ',
}) async {
  await _enter(tester, 'current_password', ' synthetic-current ');
  await _enter(tester, 'new_password', ' synthetic-new ');
  await _enter(tester, 'new_password_confirmation', confirmation);
}

Future<void> _deactivationDraft(WidgetTester tester) async {
  await _enter(tester, 'current_password', ' synthetic-current ');
  await _tap(tester, find.byType(CheckboxListTile));
}

void main() {
  testWidgets('settings opens the editor and back preserves Profile', (
    tester,
  ) async {
    await _open(tester, _SecurityApi());
    expect(find.text('rayna@example.com'), findsOneWidget);
    await _tap(tester, find.text('Edit profil'));
    expect(_field('first_name'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Rayna Kayla'), findsOneWidget);
    expect(
      find.byType(NavigationDestination, skipOffstage: false),
      findsNWidgets(5),
    );
    expect(
      tester
          .widget<NavigationBar>(
            find.byType(NavigationBar, skipOffstage: false),
          )
          .selectedIndex,
      0,
    );
  });

  testWidgets('direct settings access hides account data from guests', (
    tester,
  ) async {
    final account = AccountController(_SecurityApi());
    addTearDown(account.dispose);
    await account.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: AccountSettingsPage(controller: account, account: user),
      ),
    );
    expect(find.text('rayna@example.com'), findsNothing);
    expect(find.text('Ubah kata sandi'), findsNothing);
  });

  testWidgets(
    'password fields validate, focus advances and visibility is independent',
    (tester) async {
      final api = _SecurityApi();
      await _open(tester, api, 'Ubah kata sandi');
      await _tap(tester, _action('Simpan kata sandi'));
      expect(find.text('Kata sandi saat ini wajib diisi.'), findsOneWidget);
      await _passwordDraft(tester, confirmation: 'different');
      await _tap(tester, _action('Simpan kata sandi'));
      expect(
        find.text('Konfirmasi tidak cocok dengan kata sandi baru.'),
        findsOneWidget,
      );
      expect(api.calls, 0);
      final current = _field('current_password');
      await tester.ensureVisible(current);
      final toggle = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton &&
            widget.tooltip == 'Tampilkan kata sandi saat ini',
      );
      expect(find.byTooltip('Tampilkan kata sandi baru'), findsOneWidget);
      expect(
        find.byTooltip('Tampilkan konfirmasi kata sandi baru'),
        findsOneWidget,
      );
      expect(tester.getSize(toggle).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      await _tap(tester, toggle);
      expect(find.byTooltip('Sembunyikan kata sandi saat ini'), findsOneWidget);
      final inputs = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .toList();
      expect(inputs.map((input) => input.obscureText), [false, true, true]);
      await _tap(tester, current);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(inputs[1].focusNode.hasFocus, isTrue);
    },
  );

  testWidgets(
    'password change maps Django field and CSRF errors and retains session',
    (tester) async {
      final api = _SecurityApi()..failure = _wrongPassword;
      final account = await _open(tester, api, 'Ubah kata sandi');
      await _passwordDraft(tester);
      await _tap(tester, _action('Simpan kata sandi'));
      expect(find.text('Periksa kembali kata sandi saat ini.'), findsOneWidget);
      api.failure = const AccountException(
        'validator',
        code: 'validation_error',
        statusCode: 400,
        fieldErrors: {
          'new_password': ['This password is too common.'],
        },
      );
      await _enter(tester, 'current_password', ' synthetic-current-corrected ');
      await _tap(tester, _action('Simpan kata sandi'));
      expect(
        find.text(
          'Kata sandi baru ditolak. Ikuti panduan kata sandi dan coba kembali.',
        ),
        findsOneWidget,
      );
      api.failure = const AccountException(
        'Rejected',
        code: 'csrf_failed',
        statusCode: 403,
      );
      await _enter(tester, 'new_password', ' synthetic-new-corrected ');
      await _enter(
        tester,
        'new_password_confirmation',
        ' synthetic-new-corrected ',
      );
      await _tap(tester, _action('Simpan kata sandi'));
      expect(find.textContaining('Verifikasi keamanan gagal'), findsOneWidget);
      expect(account.profile, user);
      api.failure = null;
      api.pending = Completer<void>();
      final submit = _action('Simpan kata sandi');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(api.calls, 4);
      expect(find.text('Mengubah kata sandi…'), findsOneWidget);
      api.pending!.complete();
      await tester.pumpAndSettle();
      expect(api.passwordArguments, [
        ' synthetic-current-corrected ',
        ' synthetic-new-corrected ',
        ' synthetic-new-corrected ',
      ]);
      expect(
        find.text('Kata sandi berhasil diubah. Kamu tetap masuk.'),
        findsOneWidget,
      );
      expect(find.text('Pengaturan akun'), findsOneWidget);
      expect(account.profile, user);
    },
  );

  testWidgets(
    'a different account immediately invalidates the previous password draft',
    (tester) async {
      final api = _SecurityApi();
      final account = await _open(tester, api, 'Ubah kata sandi');
      await _passwordDraft(tester);
      const other = AccountProfile(
        id: 89,
        username: 'other',
        firstName: 'Other',
        lastName: 'User',
        email: 'other@example.test',
      );
      api.current = other;
      await account.refresh();
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
      await _tap(tester, find.text('Kembali'));
      expect(find.text('rayna@example.com'), findsNothing);
      expect(find.text('other@example.test'), findsNothing);
      expect(api.calls, 0);
    },
  );

  testWidgets('password expiry replaces the form and settings content', (
    tester,
  ) async {
    final api = _SecurityApi()
      ..failure = const AccountException(
        'Expired',
        code: 'authentication_required',
        statusCode: 403,
        expired: true,
      );
    final account = await _open(tester, api, 'Ubah kata sandi');
    await _passwordDraft(tester);
    await _tap(tester, _action('Simpan kata sandi'));
    expect(account.authStatus, AuthStatus.expired);
    expect(find.byType(EditableText), findsNothing);
    await _tap(tester, find.text('Kembali'));
    expect(find.text('rayna@example.com'), findsNothing);
    await _tap(tester, find.text('Kembali'));
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets(
    'deactivation starts unchecked and cancel does not send a request',
    (tester) async {
      final api = _SecurityApi();
      final account = await _open(tester, api, 'Nonaktifkan akun');
      final button = _action('Nonaktifkan akun');
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await _enter(tester, 'current_password', 'synthetic-current');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await _tap(tester, find.text('Batal'));
      expect(api.calls, 0);
      expect(account.profile, user);
    },
  );

  testWidgets(
    'deactivation preserves identity on rejection then confirmed success returns to guest',
    (tester) async {
      final api = _SecurityApi()..failure = _wrongPassword;
      final account = await _open(tester, api, 'Nonaktifkan akun');
      await _deactivationDraft(tester);
      await _tap(tester, _action('Nonaktifkan akun'));
      expect(find.text('Periksa kembali kata sandi saat ini.'), findsOneWidget);
      expect(account.profile, user);
      await _enter(tester, 'current_password', ' synthetic-current ');
      api.failure = _blocked;
      await _tap(tester, _action('Nonaktifkan akun'));
      expect(
        find.textContaining('Pengajuan yang masih menunggu'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Batal'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('Penonaktifan diblokir. Tinjau pengajuan dan jadwalmu.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Pengaturan akun'));
      await _tap(tester, find.text('Nonaktifkan akun'));
      await _deactivationDraft(tester);
      expect(account.profile, user);
      api.failure = const AccountException(
        'Denied',
        code: 'account_closure_not_allowed',
        statusCode: 403,
      );
      await _tap(tester, _action('Nonaktifkan akun'));
      expect(
        find.textContaining('tidak mendukung penonaktifan mandiri'),
        findsOneWidget,
      );
      expect(account.profile, user);
      api.failure = null;
      api.pending = Completer<void>();
      final submit = _action('Nonaktifkan akun');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(api.calls, 4);
      expect(find.text('Menonaktifkan akun…'), findsOneWidget);
      api.pending!.complete();
      await tester.pumpAndSettle();
      expect(api.deactivationPassword, ' synthetic-current ');
      expect(api.confirmation, isTrue);
      expect(account.authStatus, AuthStatus.guest);
      expect(find.text('Akun berhasil dinonaktifkan.'), findsOneWidget);
      expect(find.text('Pengaturan akun'), findsNothing);
      expect(find.text('Masuk'), findsOneWidget);
    },
  );

  for (final isDeactivation in [false, true]) {
    testWidgets(
      '${isDeactivation ? 'deactivation' : 'password'} timeout checks the session without replay',
      (tester) async {
        final api = _SecurityApi()..failure = _timeout;
        final account = await _open(
          tester,
          api,
          isDeactivation ? 'Nonaktifkan akun' : 'Ubah kata sandi',
        );
        await (isDeactivation
            ? _deactivationDraft(tester)
            : _passwordDraft(tester));
        await _tap(
          tester,
          _action(isDeactivation ? 'Nonaktifkan akun' : 'Simpan kata sandi'),
        );
        expect(
          find.textContaining('Hasil tindakan belum diketahui'),
          findsOneWidget,
        );
        expect(find.byType(EditableText), findsNothing);
        if (isDeactivation) api.current = null;
        await _tap(tester, find.text('Periksa sesi'));
        expect(api.calls, 1);
        expect(
          account.authStatus,
          isDeactivation ? AuthStatus.guest : AuthStatus.authenticated,
        );
        expect(find.textContaining('berhasil'), findsNothing);
        expect(find.byType(EditableText), findsNothing);
      },
    );
  }

  testWidgets(
    'narrow security form stays scrollable with large text and keyboard insets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = _SecurityApi()..failure = _blocked;
      await _open(tester, api, 'Nonaktifkan akun');
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      await tester.pumpAndSettle();
      await _deactivationDraft(tester);
      await _tap(tester, _action('Nonaktifkan akun'));
      final error = find.textContaining('Pengajuan yang masih menunggu');
      await tester.ensureVisible(error);
      await tester.pumpAndSettle();
      expect(error, findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
