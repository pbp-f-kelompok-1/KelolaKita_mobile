import 'package:flutter_test/flutter_test.dart';
import 'package:kelolakita_mobile/features/account/account_profile.dart';

void main() {
  test('account envelope is typed and rejects missing fields', () {
    final envelope = {
      'account': {
        'id': 42,
        'username': 'rayna',
        'first_name': 'Rayna',
        'last_name': 'Kayla',
        'email': 'rayna@example.com',
        'full_name': 'Rayna Kayla',
        'is_active': true,
        'profile': {
          'role': 'user',
          'phone_number': '',
          'address': '',
          'avatar_url': '',
          'updated_at': '2026-12-05T10:30:00+07:00',
        },
      },
    };
    final account = AccountProfile.fromEnvelope(envelope);
    expect(account.id, 42);
    expect(account.role, 'user');
    expect(account.phoneNumber, '');
    expect(
      () => AccountProfile.fromEnvelope({'account': {}}),
      throwsFormatException,
    );
    expect(() => ProfilePatch({'is_active': 'false'}), throwsFormatException);
    expect(ProfilePatch({'phone_number': ''}).toJson(), {'phone_number': ''});
  });
}
