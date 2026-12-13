enum AccountStatus {
  ACTIVE,
  SUSPENDED,
}

enum VerificationStatus {
  PENDING,
  APPROVED,
  REJECTED,
}

class AppUser {
  AppUser({
    required this.userId,
    required this.userName,
    required this.email,
    this.role = 'customer',
    this.accountStatus = AccountStatus.ACTIVE,
  });

  final String userId;
  String userName;
  final String email;
  final String role;
  AccountStatus accountStatus;

  bool updateProfile(String newUserName) {
    String trimmed = newUserName.trim();
    if (trimmed.isEmpty == true) {
      return false;
    }

    userName = trimmed;
    return true;
  }

  void suspend() {
    accountStatus = AccountStatus.SUSPENDED;
  }

  void activate() {
    accountStatus = AccountStatus.ACTIVE;
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'email': email,
      'role': role,
      'accountStatus': accountStatus.name,
    };
  }

  static AccountStatus parseAccountStatus(Object rawValue) {
    String upperValue = rawValue.toString().toUpperCase();
    for (int i = 0; i < AccountStatus.values.length; i++) {
      AccountStatus item = AccountStatus.values[i];
      if (item.name == upperValue) {
        return item;
      }
    }

    return AccountStatus.ACTIVE;
  }

  static String readStringField(
    Map<String, dynamic> map,
    String key,
    String fallback,
  ) {
    if (map.containsKey(key) == false) {
      return fallback;
    }

    dynamic entryValue = map[key];
    if (entryValue == null) {
      return fallback;
    }

    Object rawValue = entryValue;
    String text = rawValue.toString().trim();
    if (text.isEmpty == true) {
      return fallback;
    }

    return text;
  }

  static AccountStatus readAccountStatusField(Map<String, dynamic> map) {
    if (map.containsKey('accountStatus') == false) {
      return AccountStatus.ACTIVE;
    }

    dynamic entryValue = map['accountStatus'];
    if (entryValue == null) {
      return AccountStatus.ACTIVE;
    }

    Object rawStatus = entryValue;
    return parseAccountStatus(rawStatus);
  }

  factory AppUser.fromMap(Map<String, dynamic> map, String fallbackId) {
    String resolvedId = readStringField(map, 'userId', fallbackId);
    String resolvedName = readStringField(map, 'userName', '');
    String resolvedEmail = readStringField(map, 'email', '');
    String resolvedRole = readStringField(map, 'role', 'customer');
    AccountStatus resolvedStatus = readAccountStatusField(map);

    return AppUser(
      userId: resolvedId,
      userName: resolvedName,
      email: resolvedEmail,
      role: resolvedRole,
      accountStatus: resolvedStatus,
    );
  }
}

class Customer extends AppUser {
  Customer({
    required super.userId,
    required super.userName,
    required super.email,
    super.accountStatus = AccountStatus.ACTIVE,
  }) : super(role: 'customer');

  factory Customer.fromMap(Map<String, dynamic> map, String fallbackId) {
    AppUser baseUser = AppUser.fromMap(map, fallbackId);
    return Customer(
      userId: baseUser.userId,
      userName: baseUser.userName,
      email: baseUser.email,
      accountStatus: baseUser.accountStatus,
    );
  }
}

class Owner extends AppUser {
  Owner({
    required super.userId,
    required super.userName,
    required super.email,
    super.accountStatus = AccountStatus.ACTIVE,
    this.verificationStatus = VerificationStatus.PENDING,
  }) : super(role: 'owner');

  VerificationStatus verificationStatus;

  static VerificationStatus parseVerificationStatus(Object rawValue) {
    String upperValue = rawValue.toString().toUpperCase();
    for (int i = 0; i < VerificationStatus.values.length; i++) {
      VerificationStatus item = VerificationStatus.values[i];
      if (item.name == upperValue) {
        return item;
      }
    }

    return VerificationStatus.PENDING;
  }

  static VerificationStatus readVerificationStatusField(Map<String, dynamic> map) {
    if (map.containsKey('verificationStatus') == false) {
      return VerificationStatus.PENDING;
    }

    dynamic entryValue = map['verificationStatus'];
    if (entryValue == null) {
      return VerificationStatus.PENDING;
    }

    Object rawStatus = entryValue;
    return parseVerificationStatus(rawStatus);
  }

  factory Owner.fromMap(Map<String, dynamic> map, String fallbackId) {
    AppUser baseUser = AppUser.fromMap(map, fallbackId);
    VerificationStatus resolvedVerification = readVerificationStatusField(map);

    return Owner(
      userId: baseUser.userId,
      userName: baseUser.userName,
      email: baseUser.email,
      accountStatus: baseUser.accountStatus,
      verificationStatus: resolvedVerification,
    );
  }

  @override
  Map<String, dynamic> toMap() {
    Map<String, dynamic> data = super.toMap();
    data['verificationStatus'] = verificationStatus.name;
    return data;
  }
}