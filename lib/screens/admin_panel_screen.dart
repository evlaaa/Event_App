import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/event_model.dart';
import '../widgets/bottom_nav_bar.dart';
import 'create_event_screen.dart';
import 'admin_event_detail_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  bool isCreating = false;

  String formatDate(dynamic date) {
    try {
      if (date is Timestamp) {
        final dt = date.toDate();
        return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
      } else if (date is String) {
        return date;
      }
      return 'Tarih belirtilmemiş';
    } catch (e) {
      return 'Tarih belirtilmemiş';
    }
  }

  void showCreateEventDialog() {
    final title = TextEditingController();
    final description = TextEditingController();
    final location = TextEditingController();
    final image = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String visibility = 'public'; // "public" veya "private"
    String? generatedInviteCode;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Yeni Etkinlik Oluştur'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(
                    labelText: 'Başlık',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(
                    labelText: 'Açıklama',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(
                    labelText: 'Konum',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: image,
                  decoration: const InputDecoration(
                    labelText: 'Görsel URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: const Text('Tarih'),
                  subtitle: Text(
                    '${selectedDate.day.toString().padLeft(2, '0')}.${selectedDate.month.toString().padLeft(2, '0')}.${selectedDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() => selectedDate = date);
                    }
                  },
                ),
                const SizedBox(height: 12),
                
                // Etkinlik türü seçimi
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Etkinlik Türü',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                RadioListTile<String>(
                  title: const Text('Herkese Açık'),
                  subtitle: const Text('Herkes görebilir ve katılabilir'),
                  value: 'public',
                  groupValue: visibility,
                  onChanged: (value) {
                    setDialogState(() {
                      visibility = value!;
                      generatedInviteCode = null; // Public seçilirse kodu sıfırla
                    });
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Özel (Davet Kodu ile)'),
                  subtitle: const Text('Sadece davet kodu ile erişilebilir'),
                  value: 'private',
                  groupValue: visibility,
                  onChanged: (value) {
                    setDialogState(() {
                      visibility = value!;
                      // Private seçilirse otomatik kod oluştur
                      generatedInviteCode = EventModel.generateInviteCode();
                    });
                  },
                ),
                
                // Davet kodu gösterimi (private ise)
                if (visibility == 'private' && generatedInviteCode != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.key, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Davet Kodu',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                generatedInviteCode!,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: generatedInviteCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Davet kodu kopyalandı! 📋'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (title.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lütfen başlık girin')),
                  );
                  return;
                }

                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return;

                // Event oluştur
                final eventData = {
                  'title': title.text.trim(),
                  'description': description.text.trim(),
                  'location': location.text.trim(),
                  'imageUrl': image.text.trim(),
                  'date': Timestamp.fromDate(selectedDate),
                  'createdBy': user.email ?? 'admin',
                  'createdByUid': user.uid,
                  'createdAt': FieldValue.serverTimestamp(),
                  'visibility': visibility,
                  'status': 'active',
                };

                // Davet kodu varsa ekle
                if (visibility == 'private' && generatedInviteCode != null) {
                  eventData['inviteCode'] = generatedInviteCode!;
                }

                // Firestore'a ekle
                final eventRef = await FirebaseFirestore.instance
                    .collection('events')
                    .add(eventData);

                // Eğer private ise inviteCodes collection'a da ekle
                if (visibility == 'private' && generatedInviteCode != null) {
                  await FirebaseFirestore.instance
                      .collection('inviteCodes')
                      .doc(generatedInviteCode)
                      .set({
                    'eventId': eventRef.id,
                    'createdByUid': user.uid,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                }

                // Kullanıcının events koleksiyonuna da ekle (oluşturduğu etkinlikler için)
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('events')
                    .doc(eventRef.id)
                    .set({
                  'userId': user.uid,
                  'userEmail': user.email,
                  'userName': user.displayName ?? 'Kullanıcı',
                  'joinedAt': FieldValue.serverTimestamp(),
                  'eventTitle': title.text.trim(),
                  'eventDate': Timestamp.fromDate(selectedDate),
                  'eventStatus': 'active',
                  'isCreator': true,
                });

                Navigator.pop(context);
                
                // Başarı mesajı
                if (visibility == 'private') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Özel etkinlik oluşturuldu! Davet Kodu: $generatedInviteCode 🎉'),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Etkinlik oluşturuldu! 🎉')),
                  );
                }
              },
              child: const Text('Oluştur'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> deleteEvent(String eventId, String? inviteCode) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Etkinliği Sil'),
        content: const Text('Bu etkinliği silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Participants listesini al
      final participantsSnapshot = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .collection('participants')
          .get();
      
      // Her participant için users koleksiyonundan da sil
      final batch = FirebaseFirestore.instance.batch();
      
      for (var participantDoc in participantsSnapshot.docs) {
        final userId = participantDoc.id;
        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('events')
              .doc(eventId),
        );
      }
      
      // Etkinliği sil
      batch.delete(FirebaseFirestore.instance.collection('events').doc(eventId));
      
      // Davet kodu varsa onu da sil
      if (inviteCode != null) {
        batch.delete(FirebaseFirestore.instance.collection('inviteCodes').doc(inviteCode));
      }
      
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik silindi')),
      );
    }
  }

  Future<void> cancelEvent(String eventId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Etkinliği İptal Et'),
        content: const Text('Bu etkinliği iptal etmek istediğinize emin misiniz? İptal edilen etkinlikler yeniden aktif hale getirilemez.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Participants listesini al
      final participantsSnapshot = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .collection('participants')
          .get();
      
      // Her participant için users koleksiyonunda eventStatus'u güncelle
      final batch = FirebaseFirestore.instance.batch();
      
      for (var participantDoc in participantsSnapshot.docs) {
        final userId = participantDoc.id;
        batch.update(
          FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('events')
              .doc(eventId),
          {'eventStatus': 'cancelled'},
        );
      }
      
      // Event'in status'ünü güncelle
      batch.update(
        FirebaseFirestore.instance.collection('events').doc(eventId),
        {'status': 'cancelled'},
      );
      
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik iptal edildi')),
      );
    }
  }

  void showEditEventDialog(String eventId, Map<String, dynamic> currentData) {
    final title = TextEditingController(text: currentData['title']);
    final description = TextEditingController(text: currentData['description']);
    final location = TextEditingController(text: currentData['location']);
    final image = TextEditingController(text: currentData['imageUrl'] ?? currentData['image']);
    DateTime selectedDate = (currentData['date'] as Timestamp).toDate();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Etkinliği Düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(
                    labelText: 'Başlık',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(
                    labelText: 'Açıklama',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(
                    labelText: 'Konum',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: image,
                  decoration: const InputDecoration(
                    labelText: 'Görsel URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: const Text('Tarih'),
                  subtitle: Text(
                    '${selectedDate.day.toString().padLeft(2, '0')}.${selectedDate.month.toString().padLeft(2, '0')}.${selectedDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() => selectedDate = date);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (title.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lütfen başlık girin')),
                  );
                  return;
                }

                await FirebaseFirestore.instance
                    .collection('events')
                    .doc(eventId)
                    .update({
                  'title': title.text.trim(),
                  'description': description.text.trim(),
                  'location': location.text.trim(),
                  'imageUrl': image.text.trim(),
                  'date': Timestamp.fromDate(selectedDate),
                });

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Etkinlik güncellendi! ✏️')),
                );
              },
              child: const Text('Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.split(' ').first ?? 'Kullanıcı';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yönetim'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Hoş geldin mesajı - Yanyana tasarım
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF7CB9E8), Color(0xFF5A9FD4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.2),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.waving_hand,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Hoş geldin, $displayName',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Etkinlik Ekle butonu
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreateEventScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7CB9E8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: Colors.white,
                  size: 24,
                ),
                label: const Text(
                  'Yeni Etkinlik Oluştur',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),

          // Kullanıcının oluşturduğu etkinlikler
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() {}); // Listeyi yenile
              },
              child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .where('createdByUid', isEqualTo: user?.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Hata: ${snapshot.error}'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_busy, size: 80, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Henüz etkinlik oluşturmadınız',
                          style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                final events = snapshot.data!.docs;

                // Client-side tarih sıralaması (en yeni önce)
                events.sort((a, b) {
                  final aDate = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                  final bDate = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                  if (aDate == null) return 1;
                  if (bDate == null) return -1;
                  return bDate.compareTo(aDate); // descending
                });

                return ListView.builder(
                  itemCount: events.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemBuilder: (context, index) {
                    final doc = events[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final title = data['title'] ?? 'Başlık Yok';
                    final imageUrl = data['imageUrl'] ?? data['image'] ?? '';
                    final date = data['date'];
                    final status = data['status'] ?? 'active';
                    final visibility = data['visibility'] ?? 'public';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () async {
                          // Detay sayfasına git
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AdminEventDetailScreen(event: doc),
                            ),
                          );
                          // Eğer değişiklik olduysa yenile
                          if (result == true) {
                            setState(() {});
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: status == 'cancelled' 
                                ? Border.all(color: Colors.orange, width: 2)
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  // Görsel
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: imageUrl.isNotEmpty
                                        ? Image.network(
                                            imageUrl,
                                            width: 80,
                                            height: 80,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                width: 80,
                                                height: 80,
                                                color: Colors.grey[300],
                                            child: const Icon(Icons.image, size: 40, color: Colors.grey),
                                          );
                                        },
                                      )
                                    : Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.grey[300],
                                        child: const Icon(Icons.event, size: 40, color: Colors.grey),
                                      ),
                              ),
                              const SizedBox(width: 16),

                              // Başlık ve tarih
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: status == 'cancelled' 
                                                  ? Colors.grey 
                                                  : Colors.black87,
                                              decoration: status == 'cancelled'
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        // Özel etkinlik badge
                                        if (visibility == 'private')
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue[100],
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'ÖZEL',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      formatDate(date),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    if (status == 'cancelled') ...[
                                      const SizedBox(height: 4),
                                      const Text(
                                        '❌ İptal Edildi',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              // Sağ üst - Info butonu
                              IconButton(
                                onPressed: () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AdminEventDetailScreen(event: doc),
                                    ),
                                  );
                                  if (result == true && mounted) {
                                    setState(() {});
                                  }
                                },
                                icon: SvgPicture.asset(
                                  'assets/icons/info.svg',
                                  width: 24,
                                  height: 24,
                                  colorFilter: const ColorFilter.mode(Color(0xFF3178C6), BlendMode.srcIn),
                                ),
                                color: Colors.blue,
                                tooltip: 'Detaylar',
                              ),
                            ],
                          ),
                        ],
                      ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}


