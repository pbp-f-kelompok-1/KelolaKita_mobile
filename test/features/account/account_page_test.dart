import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_access_page.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_controller.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';
import 'package:kelolakita_mobile/features/location/location_page.dart';
import 'package:kelolakita_mobile/features/schedule/schedule_page.dart';
import 'package:kelolakita_mobile/features/submission/submission_page.dart';
import 'package:kelolakita_mobile/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const user = AccountProfile(
  username: 'rayna',
  firstName: 'Rayna',
  lastName: 'Kayla',
  email: 'rayna@example.com',
  points: 17,
);

class FakeAccountApi extends AccountApi {
  AccountProfile? current;
  Completer<AccountProfile?>? pendingRestore;
  AccountException? restoreFailure;
  String? password;
  bool? rememberMe;
  Completer<AccountProfile>? pendingLogin;
  AccountException? registrationFailure;
  Map<String, String>? patch;
  int loginCalls = 0;
  int restoreCalls = 0;
  @override
  Future<AccountProfile?> restore() async {
    restoreCalls++;
    if (pendingRestore != null) return pendingRestore!.future;
    if (restoreFailure != null) throw restoreFailure!;
    return current;
  }

  @override
  Future<AccountProfile> login(
    String username,
    String password, {
    bool rememberMe = true,
  }) async {
    loginCalls++;
    this.password = password;
    this.rememberMe = rememberMe;
    final signedIn = await (pendingLogin?.future ?? Future.value(user));
    current = signedIn;
    return signedIn;
  }

  @override
  Future<AccountProfile> register(Map<String, String> fields) async {
    if (registrationFailure case final failure?) throw failure;
    return current = user;
  }

  @override
  Future<AccountProfile> updateProfile(Map<String, String> fields) async {
    patch = Map.of(fields);
    return current = AccountProfile(
      username: user.username,
      firstName: fields['first_name'] ?? current!.firstName,
      lastName: fields['last_name'] ?? current!.lastName,
      email: fields['email'] ?? current!.email,
      phoneNumber: fields['phone_number'] ?? current!.phoneNumber,
      address: fields['address'] ?? current!.address,
      avatarUrl: fields['avatar_url'] ?? current!.avatarUrl,
    );
  }

  @override
  Future<AccountProfile> profile({bool notifySessionExpired = true}) async =>
      current!;
  @override
  Future<void> logout() async => current = null;
}

void main() {
  testWidgets('loading, unavailable recovery, and expired feedback', (
    tester,
  ) async {
    final api = FakeAccountApi()..pendingRestore = Completer<AccountProfile?>();
    final controller = AccountController(api);
    addTearDown(controller.dispose);
    await tester.pumpWidget(KelolaKitaApp(accountController: controller));
    await tester.tap(find.byTooltip('Profil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Memuat akunmu...'), findsOneWidget);
    api.pendingRestore!.completeError(const AccountException('Offline'));
    await tester.pumpAndSettle();
    expect(find.text('Akun belum dapat diverifikasi'), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
    api.pendingRestore = null;
    api.current = user;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Rayna Kayla'), findsOneWidget);
    await controller.logout();
    await tester.pumpAndSettle();
    api.restoreFailure = const AccountException('Expired', expired: true);
    await controller.initialize();
    await tester.pumpAndSettle();
    expect(
      controller.authStatus,
      AuthStatus.expired,
      reason: 'Restore failure: ${controller.error}',
    );
    expect(find.text(controller.error!), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  Future<AccountController> open(
    WidgetTester tester,
    FakeAccountApi api,
  ) async {
    final controller = AccountController(api);
    await tester.pumpWidget(KelolaKitaApp(accountController: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    addTearDown(controller.dispose);
    return controller;
  }

  testWidgets(
    'login validates required fields and displays the signed-in profile',
    (tester) async {
      final api = FakeAccountApi();
      await open(tester, api);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Masuk ke KelolaKita'));
      await tester.tap(find.text('Masuk ke KelolaKita'));
      await tester.pumpAndSettle();
      expect(find.text('Nama pengguna wajib diisi.'), findsOneWidget);
      expect(api.loginCalls, 0);
      await tester.enterText(find.byKey(const ValueKey('username')), 'rayna');
      await tester.enterText(
        find.byKey(const ValueKey('password1')),
        ' secret pass ',
      );
      await tester.ensureVisible(find.text('Masuk ke KelolaKita'));
      await tester.tap(find.text('Masuk ke KelolaKita'));
      await tester.pumpAndSettle();
      expect(find.text('Rayna Kayla'), findsOneWidget);
      expect(find.text('17 poin dampak'), findsOneWidget);
      expect(api.password, ' secret pass ');
      expect(api.rememberMe, isFalse);
      expect(find.byType(BackButton), findsOneWidget);
    },
  );

  testWidgets(
    'restored account can edit its profile and logout after confirmation',
    (tester) async {
      final api = FakeAccountApi()..current = user;
      await open(tester, api);
      await tester.ensureVisible(find.text('Edit profil'));
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('first_name')),
        'Nama Baru',
      );
      await tester.pump();
      await tester.ensureVisible(find.text('Simpan perubahan'));
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(find.text('Nama Baru Kayla'), findsOneWidget);
      expect(api.patch, {'first_name': 'Nama Baru'});
      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(api.current, isNotNull);
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Akun kamu'), findsOneWidget);
      expect(api.current, isNull);
    },
  );

  testWidgets('profile settings is visible before details across viewports', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const longProfile = AccountProfile(
      username: 'rimba',
      firstName: 'Nama depan pengguna dengan beberapa kata',
      lastName: 'Nama belakang panjang untuk menguji baris berikutnya',
      email: 'akun.pengujian.tampilan.yang.sangat.panjang@example.test',
      address: 'Jalan Kelola Sampah Nomor 79, Kecamatan dengan Nama Panjang',
    );
    await open(tester, FakeAccountApi()..current = longProfile);
    final settings = find.widgetWithText(OutlinedButton, 'Pengaturan akun');
    final details = find.text('Informasi pribadi');
    for (final width in [390.0, 430.0, 768.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpAndSettle();
      expect(settings.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(settings).dy,
        lessThan(tester.getTopLeft(details).dy),
      );
      expect(tester.getSize(settings).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    }
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.text('Ubah kata sandi'), findsOneWidget);
  });

  testWidgets(
    'registration supports a narrow screen and validates password confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, FakeAccountApi());
      await tester.tap(find.text('Daftar akun'));
      await tester.pumpAndSettle();
      for (final entry in {
        'username': 'rayna',
        'first_name': 'Rayna',
        'last_name': 'Kayla',
        'email': 'rayna@example.com',
        'password1': 'strong-password',
        'password2': 'different-password',
      }.entries) {
        await tester.ensureVisible(find.byKey(ValueKey(entry.key)));
        await tester.enterText(find.byKey(ValueKey(entry.key)), entry.value);
      }
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Buat akun KelolaKita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat akun KelolaKita'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('password2')),
        'strong-password',
      );
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Buat akun KelolaKita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat akun KelolaKita'));
      await tester.pumpAndSettle();
      expect(find.text('Rayna Kayla'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'password visibility and remember-me work during a single login',
    (tester) async {
      final api = FakeAccountApi()..pendingLogin = Completer<AccountProfile>();
      await open(tester, api);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      final password = find.byKey(const ValueKey('password1'));
      final editable = find.descendant(
        of: password,
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(editable).obscureText, isTrue);
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();
      expect(tester.widget<EditableText>(editable).obscureText, isFalse);
      await tester.enterText(find.byKey(const ValueKey('username')), 'rayna');
      await tester.enterText(password, ' synthetic pass ');
      await tester.ensureVisible(find.text('Ingat sesi di perangkat ini'));
      await tester.tap(find.text('Ingat sesi di perangkat ini'));
      final submit = find.text('Masuk ke KelolaKita');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(api.rememberMe, isTrue);
      expect(api.loginCalls, 1);
      expect(find.text('Sedang masuk…'), findsOneWidget);
      api.pendingLogin!.complete(user);
      await tester.pumpAndSettle();
      expect(find.text('Rayna Kayla'), findsOneWidget);
    },
  );

  testWidgets(
    'registration keeps its draft when Django rejects duplicate fields',
    (tester) async {
      final api = FakeAccountApi()
        ..registrationFailure = const AccountException(
          'Validation failed',
          code: 'validation_error',
          statusCode: 400,
          fieldErrors: {
            'username': ['A user with that username already exists.'],
            'email': ['Email ini sudah digunakan oleh akun lain.'],
          },
        );
      await open(tester, api);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      final register = find.text('Belum punya akun? Daftar');
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      expect(find.byType(AccountAccessPage), findsOneWidget);
      expect(find.text('Mulai perjalananmu'), findsOneWidget);
      for (final entry in {
        'first_name': 'Rayna',
        'last_name': 'Kayla',
        'email': 'rayna@example.com',
        'username': 'rayna',
        'password1': 'strong-example',
        'password2': 'strong-example',
      }.entries) {
        final field = find.byKey(ValueKey(entry.key));
        await tester.ensureVisible(field);
        await tester.enterText(field, entry.value);
      }
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Buat akun KelolaKita');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Nama pengguna sudah digunakan.'), findsOneWidget);
      expect(find.text('Alamat email sudah digunakan.'), findsOneWidget);
      final email = tester.widget<TextFormField>(
        find.byKey(const ValueKey('email')),
      );
      expect(email.controller!.text, 'rayna@example.com');
    },
  );

  testWidgets(
    'edit prefills and clears an optional value without sending other fields',
    (tester) async {
      const withPhone = AccountProfile(
        username: 'rayna',
        firstName: 'Rayna',
        lastName: 'Kayla',
        email: 'rayna@example.com',
        phoneNumber: '0812345678',
      );
      final api = FakeAccountApi()..current = withPhone;
      await open(tester, api);
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      final phone = find.byKey(const ValueKey('phone_number'));
      expect(
        tester.widget<TextFormField>(phone).controller!.text,
        '0812345678',
      );
      final save = find.widgetWithText(FilledButton, 'Simpan perubahan');
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.ensureVisible(phone);
      await tester.enterText(phone, '');
      await tester.pump();
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(api.patch, {'phone_number': ''});
      expect(api.current!.phoneNumber, isEmpty);
    },
  );

  testWidgets(
    'back protects drafts, then a different identity invalidates them',
    (tester) async {
      final api = FakeAccountApi()..current = user;
      final account = await open(tester, api);
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      final name = find.byKey(const ValueKey('first_name'));
      await tester.enterText(name, 'Draft personal');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);
      await tester.tap(find.text('Lanjut mengedit'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(name).controller!.text,
        'Draft personal',
      );
      api.current = const AccountProfile(
        id: 77,
        username: 'another',
        firstName: 'Akun',
        lastName: 'Lain',
        email: 'another@example.com',
      );
      await account.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Draft personal'), findsNothing);
      expect(find.text('Simpan perubahan'), findsNothing);
      await tester.tap(find.text('Kembali ke profil'));
      await tester.pumpAndSettle();
      expect(find.text('Akun Lain'), findsOneWidget);
      expect(api.patch, isNull);
    },
  );

  testWidgets(
    'long profile and invalid avatar fit at 320 pixels with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = FakeAccountApi()
        ..current = const AccountProfile(
          username: 'forest_member_with_a_long_name',
          firstName: 'Anggota Komunitas Lingkungan',
          lastName: 'KelolaKita Jakarta Selatan',
          email: 'forest_member_with_a_long_name@example.com',
          role: 'partner',
          avatarUrl: 'file:///local/private.png',
        );
      await open(tester, api);
      expect(
        find.byKey(const ValueKey('account-avatar-initials')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Mitra'));
      expect(find.text('Mitra'), findsOneWidget);
      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('all shell destinations share one ordinary account lifecycle', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const geolocator = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(geolocator, (call) async {
      expect(call.method, 'isLocationServiceEnabled');
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(geolocator, null));
    final api = FakeAccountApi();
    final account = await open(tester, api);
    expect(find.text('Akun kamu'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    const labels = ['Beranda', 'Peta', 'Ajukan', 'Jadwal', 'Edukasi'];
    void verifyBottomBar(int index) {
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, index);
      expect(bar.destinations.length, 5);
      expect(bar.destinations.cast<NavigationDestination>().map((d) => d.label), labels);
      final bounds = tester.getRect(find.byType(NavigationBar));
      final buttons = find.byType(NavigationDestination);
      for (var i = 0; i < 5; i++) {
        final rect = tester.getRect(buttons.at(i));
        expect(rect.width, closeTo(bounds.width / 5, 0.1));
        expect(rect.left, closeTo(bounds.left + i * bounds.width / 5, 0.1));
      }
      expect(find.byTooltip('Profil'), findsOneWidget);
    }
    verifyBottomBar(0);
    Future<void> select(String label, Finder destination) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(destination, findsOneWidget);
      verifyBottomBar(labels.indexOf(label));
    }


    await select('Beranda', find.text('KelolaKita'));
    await select('Peta', find.byType(LocationPage));
    await select('Ajukan', find.byType(SubmissionPage));
    await select('Jadwal', find.byType(SchedulePage));
    final education = find.text('Edukasi & komunitas');
    await select('Edukasi', education);

    expect(await account.login('rayna', 'synthetic password'), isTrue);
    await tester.pumpAndSettle();
    expect(education, findsOneWidget);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Rayna Kayla'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(education, findsOneWidget);
    expect(await account.logout(), isTrue);
    await tester.pumpAndSettle();
    expect(education, findsOneWidget);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Akun kamu'), findsOneWidget);
    expect(find.text('Rayna Kayla'), findsNothing);
    expect(api.restoreCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
