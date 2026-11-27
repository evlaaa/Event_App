import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class EventModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final String imageUrl;
  final DateTime date;
  final String? time; // Saat bilgisi (örn: "14:00")
  final String? duration; // Süre (örn: "2 saat", "90 dakika")
  final String createdByUid;
  final String createdBy;
  final DateTime? createdAt;
  final String visibility; // "public" veya "private"
  final String? inviteCode; // 6 haneli kod (private etkinlikler için)
  final String status; // "active", "completed", "cancelled"

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.imageUrl,
    required this.date,
    this.time,
    this.duration,
    required this.createdByUid,
    required this.createdBy,
    this.createdAt,
    this.visibility = 'public',
    this.inviteCode,
    this.status = 'active',
  });

  // Firestore'dan Event modeline dönüştürme
  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EventModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      time: data['time'],
      duration: data['duration'],
      createdByUid: data['createdByUid'] ?? '',
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      visibility: data['visibility'] ?? 'public',
      inviteCode: data['inviteCode'],
      status: data['status'] ?? 'active',
    );
  }

  // Event modelinden Firestore'a dönüştürme
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'location': location,
      'imageUrl': imageUrl,
      'date': Timestamp.fromDate(date),
      if (time != null) 'time': time,
      if (duration != null) 'duration': duration,
      'createdByUid': createdByUid,
      'createdBy': createdBy,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'visibility': visibility,
      if (inviteCode != null) 'inviteCode': inviteCode,
      'status': status,
    };
  }

  // 6 haneli davet kodu oluşturma (A-Z, 0-9)
  static String generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // Davet kodu ile etkinlik arama
  static Future<EventModel?> findByInviteCode(String inviteCode) async {
    try {
      // inviteCodes collection'da kodu ara
      final inviteCodeDoc = await FirebaseFirestore.instance
          .collection('inviteCodes')
          .doc(inviteCode.toUpperCase())
          .get();

      if (!inviteCodeDoc.exists) {
        return null;
      }

      final eventId = inviteCodeDoc.data()?['eventId'];
      if (eventId == null) {
        return null;
      }

      // Event'i getir
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get();

      if (!eventDoc.exists) {
        return null;
      }

      return EventModel.fromFirestore(eventDoc);
    } catch (e) {
      print('Davet kodu ile etkinlik arama hatası: $e');
      return null;
    }
  }

  // Etkinlik durumunu güncelleme
  Future<void> updateStatus(String newStatus) async {
    await FirebaseFirestore.instance
        .collection('events')
        .doc(id)
        .update({'status': newStatus});
  }

  // Etkinlik bilgilerini güncelleme
  Future<void> updateEvent({
    String? title,
    String? description,
    String? location,
    String? imageUrl,
    DateTime? date,
  }) async {
    final updates = <String, dynamic>{};

    if (title != null) updates['title'] = title;
    if (description != null) updates['description'] = description;
    if (location != null) updates['location'] = location;
    if (imageUrl != null) updates['imageUrl'] = imageUrl;
    if (date != null) updates['date'] = Timestamp.fromDate(date);

    if (updates.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('events')
          .doc(id)
          .update(updates);
    }
  }

  // Tarihi geçmiş mi kontrol et ve durumu güncelle
  Future<void> checkAndUpdateExpiredStatus() async {
    if (status == 'active' && date.isBefore(DateTime.now())) {
      await updateStatus('completed');
    }
  }

  // Etkinlik bilgilerinin kopyası oluşturma
  EventModel copyWith({
    String? id,
    String? title,
    String? description,
    String? location,
    String? imageUrl,
    DateTime? date,
    String? createdByUid,
    String? createdBy,
    DateTime? createdAt,
    String? visibility,
    String? inviteCode,
    String? status,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      imageUrl: imageUrl ?? this.imageUrl,
      date: date ?? this.date,
      createdByUid: createdByUid ?? this.createdByUid,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      visibility: visibility ?? this.visibility,
      inviteCode: inviteCode ?? this.inviteCode,
      status: status ?? this.status,
    );
  }
}
