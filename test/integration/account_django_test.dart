import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_api.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';

import '../features/account/account_api_test.dart' show MemorySessionStore;

const testUrl = String.fromEnvironment('ACCOUNT_TEST_URL');

void main() {
  test(
    'real Django REST account lifecycle',
    () async {
      final store = MemorySessionStore();
      final api = AccountApi(baseUrl: testUrl, store: store);
      final username = 'flutter_${DateTime.now().microsecondsSinceEpoch}';
      const firstPassword = 'Kk!test-dampak-4827';
      const nextPassword = 'Kk!test-dampak-5928';
      final registered = await api.register({
        'username': username,
        'first_name': 'Flutter',
        'last_name': 'Pengujian',
        'email': '$username@example.com',
        'password1': firstPassword,
        'password2': firstPassword,
      });
      expect(registered.username, username);
      expect(registered.role, 'user');
      expect(store.values.values.single, isNot(contains(firstPassword)));
      final reopened = AccountApi(baseUrl: testUrl, store: store);
      expect((await reopened.restore())?.username, username);
      final updated = await reopened.updateProfile({
        'first_name': 'Nama Baru',
        'phone_number': '08123456789',
      });
      expect(updated.firstName, 'Nama Baru');
      expect(updated.phoneNumber, '08123456789');
      await reopened.changePassword(firstPassword, nextPassword, nextPassword);
      expect((await reopened.profile()).username, username);
      await reopened.logout();
      expect(store.values, isEmpty);
      await expectLater(api.profile(), throwsA(isA<AccountException>()));
      await expectLater(
        reopened.login(username, firstPassword),
        throwsA(
          isA<AccountException>().having(
            (e) => e.code,
            'code',
            'invalid_credentials',
          ),
        ),
      );
      expect((await reopened.login(username, nextPassword)).username, username);
      await reopened.deactivate(nextPassword, confirmed: true);
      await expectLater(
        reopened.login(username, nextPassword),
        throwsA(
          isA<AccountException>().having(
            (e) => e.code,
            'code',
            'invalid_credentials',
          ),
        ),
      );
      api.close();
      reopened.close();
    },
    skip: testUrl.isEmpty
        ? 'Set ACCOUNT_TEST_URL to the isolated Django REST test server.'
        : false,
  );
}
