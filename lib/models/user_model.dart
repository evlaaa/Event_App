import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String firstName;
  final String lastName;
  final String username;
  final String phoneNumber;
  final String profilePhotoUrl;
  final DateTime? createdAt;
  final Map<String, dynamic> settings;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    required this.username,
    this.phoneNumber = '',
    this.profilePhotoUrl = '',
    this.createdAt,
    Map<String, dynamic>? settings,
  }) : settings = settings ??
            {
              'pushNotifications': true,
              'emailNotifications': true,
              'theme': 'light',
            };

  // Firestore'dan User modeline dönüştürme
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      username: data['username'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      profilePhotoUrl: data['profilePhotoUrl'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      settings: data['settings'] ?? {},
    );
  }

  // User modelinden Firestore'a dönüştürme
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'phoneNumber': phoneNumber,
      'profilePhotoUrl': profilePhotoUrl,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'settings': settings,
    };
  }

  // Username benzersizlik kontrolü
  static Future<bool> isUsernameAvailable(String username) async {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('username', isEqualTo: username.toLowerCase())
        .limit(1)
        .get();

    return querySnapshot.docs.isEmpty;
  }

  // Kullanıcı bilgilerini güncelleme
  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? phoneNumber,
    String? profilePhotoUrl,
  }) async {
    final updates = <String, dynamic>{};

    if (firstName != null) updates['firstName'] = firstName;
    if (lastName != null) updates['lastName'] = lastName;
    if (username != null) updates['username'] = username;
    if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
    if (profilePhotoUrl != null) updates['profilePhotoUrl'] = profilePhotoUrl;

    if (firstName != null || lastName != null) {
      updates['displayName'] = '${firstName ?? this.firstName} ${lastName ?? this.lastName}';
    }

    if (updates.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update(updates);
    }
  }

  // Ayarları güncelleme
  Future<void> updateSettings(Map<String, dynamic> newSettings) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'settings': newSettings});
  }
}
