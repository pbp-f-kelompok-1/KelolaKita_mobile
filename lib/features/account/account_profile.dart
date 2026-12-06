class AccountProfile {
  const AccountProfile({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.id = 0,
    this.serverFullName = '',
    this.isActive = true,
    this.phoneNumber = '',
    this.address = '',
    this.avatarUrl = '',
    this.role = 'user',
    this.points = 0,
    this.updatedAt = '',
  });

  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String serverFullName;
  final bool isActive;
  final String phoneNumber;
  final String address;
  final String avatarUrl;
  final String role;
  final int points;
  final String updatedAt;

  String get fullName => serverFullName.isNotEmpty
      ? serverFullName
      : ('$firstName $lastName'.trim().isEmpty
            ? username
            : '$firstName $lastName'.trim());

  static AccountProfile fromEnvelope(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['account'] is! Map<String, dynamic>) {
      throw const FormatException('Account envelope is missing.');
    }
    final account = value['account'] as Map<String, dynamic>;
    final nested = account['profile'];
    if (nested is! Map<String, dynamic>) {
      throw const FormatException('Profile is missing.');
    }
    T field<T>(Map<String, dynamic> map, String key) {
      final result = map[key];
      if (result is! T) throw FormatException('Invalid account field: $key');
      return result;
    }

    final role = field<String>(nested, 'role');
    if (!const {'user', 'manager', 'partner'}.contains(role)) {
      throw const FormatException('Invalid account role.');
    }
    final updated = field<String>(nested, 'updated_at');
    if (DateTime.tryParse(updated) == null ||
        !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(updated)) {
      throw const FormatException('Invalid profile timestamp.');
    }
    return AccountProfile(
      id: field<int>(account, 'id'),
      username: field<String>(account, 'username'),
      firstName: field<String>(account, 'first_name'),
      lastName: field<String>(account, 'last_name'),
      email: field<String>(account, 'email'),
      serverFullName: field<String>(account, 'full_name'),
      isActive: field<bool>(account, 'is_active'),
      role: role,
      points: field<int>(nested, 'points'),
      phoneNumber: field<String>(nested, 'phone_number'),
      address: field<String>(nested, 'address'),
      avatarUrl: field<String>(nested, 'avatar_url'),
      updatedAt: updated,
    );
  }

  Map<String, String> get editableFields => {
    'first_name': firstName,
    'last_name': lastName,
    'email': email,
    'phone_number': phoneNumber,
    'address': address,
    'avatar_url': avatarUrl,
  };
}

class ProfilePatch {
  ProfilePatch(Map<String, String> fields)
    : fields = Map.unmodifiable(_validated(fields));

  static const allowed = {
    'first_name',
    'last_name',
    'email',
    'phone_number',
    'address',
    'avatar_url',
  };
  final Map<String, String> fields;

  static Map<String, String> _validated(Map<String, String> input) {
    if (input.keys.any((key) => !allowed.contains(key))) {
      throw const FormatException('Unsupported profile field.');
    }
    return Map.of(input);
  }

  Map<String, dynamic> toJson() => Map.of(fields);
}

class AccountException implements Exception {
  const AccountException(
    this.message, {
    this.expired = false,
    this.code,
    this.statusCode,
    this.fieldErrors = const {},
    this.uncertain = false,
  });

  final String message;
  final bool expired;
  final String? code;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  final bool uncertain;

  @override
  String toString() => message;
}
