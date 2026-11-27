import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../widgets/bottom_nav_bar.dart';
import 'event_detail_screen.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? userModel;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (doc.exists) {
        setState(() {
          userModel = UserModel.fromFirestore(doc);
          isLoading = false;
        });
      } else {
        // User collection'da yoksa, auth bilgilerinden oluştur
        final user = FirebaseAuth.instance.currentUser!;
        userModel = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? 'Kullanıcı',
          firstName: user.displayName?.split(' ').first ?? '',
          lastName: user.displayName?.split(' ').last ?? '',
          username: user.email?.split('@').first ?? '',
        );
        // Firestore'a kaydet
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(userModel!.toFirestore());
        setState(() => isLoading = false);
      }
    } catch (e) {
      print('Kullanıcı verisi yükleme hatası: $e');
      setState(() => isLoading = false);
    }
  }

  void showEditProfileDialog() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(userModel: userModel!),
      ),
    );
    
    // Eğer profil güncellendiyse yeniden yükle
    if (result == true) {
      await loadUserData();
    }
  }

  String formatDate(dynamic date) {
    try {
      if (date is Timestamp) {
        final dt = date.toDate();
        return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
      }
      return 'Tarih belirtilmemiş';
    } catch (e) {
      return 'Tarih belirtilmemiş';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
        onRefresh: () async {
          await loadUserData();
        },
        child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              // Profil bilgileri
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.blue[100],
                child: userModel?.profilePhotoUrl.isNotEmpty == true
                    ? ClipOval(
                        child: Image.network(
                          userModel!.profilePhotoUrl,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Text(
                              userModel?.firstName.substring(0, 1).toUpperCase() ?? 'K',
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            );
                          },
                        ),
                      )
                    : Text(
                        userModel?.firstName.substring(0, 1).toUpperCase() ?? 'K',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[700],
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              
              Text(
                userModel?.displayName ?? 'Kullanıcı',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              
              Text(
                '@${userModel?.username ?? "user"}',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              
              // Bilgi kartları
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildInfoRow('envelope.svg', 'Email', userModel?.email ?? ''),
                      const Divider(height: 24),
                      _buildInfoRow('phone-flip.svg', 'Telefon', userModel?.phoneNumber.isEmpty ?? true ? 'Belirtilmemiş' : userModel!.phoneNumber),
                      const Divider(height: 24),
                      Row(
                        children: [
                          SvgPicture.asset(
                            'assets/icons/shield-trust.svg',
                            width: 24,
                            height: 24,
                            colorFilter: const ColorFilter.mode(Colors.green, BlendMode.srcIn),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hesap Durumu',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                Text(
                                  user?.emailVerified == true ? 'Doğrulanmış ✓' : 'Doğrulanmamış',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Düzenle butonu
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: showEditProfileDialog,
                  icon: SvgPicture.asset(
                    'assets/icons/pencil.svg',
                    width: 20,
                    height: 20,
                    colorFilter: const ColorFilter.mode(Colors.blue, BlendMode.srcIn),
                  ),
                  label: const Text('Profili Düzenle'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    side: const BorderSide(color: Colors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Ayarlar butonu
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                  icon: SvgPicture.asset(
                    'assets/icons/settings.svg',
                    width: 20,
                    height: 20,
                    colorFilter: const ColorFilter.mode(Colors.blue, BlendMode.srcIn),
                  ),
                  label: const Text('Ayarlar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    side: const BorderSide(color: Colors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              // Davet Edilen Etkinlikler - Sadece varsa göster
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .collection('invitedEvents')
                    .limit(1)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                    return Column(
                      children: [
                        _buildSectionTitle('Davet Edilen Etkinlikler'),
                        const SizedBox(height: 12),
                        _buildInvitedEvents(),
                        const SizedBox(height: 32),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              
              // Katıldığım Etkinlikler
              _buildSectionTitle('Katıldığım Etkinlikler'),
              const SizedBox(height: 12),
              _buildJoinedEvents(),
              const SizedBox(height: 32),
              
              // Biten Etkinlikler
              _buildSectionTitle('Geçmiş Etkinlikler'),
              const SizedBox(height: 12),
              _buildCompletedEvents(),
              const SizedBox(height: 32),
              
              // Çıkış yap butonu
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => Dialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Başlık - Kırmızı gradient header
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Color(0xFFFF6B6B), Color(0xFFEE5A6F)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: SvgPicture.asset(
                                        'assets/icons/sign-out-alt.svg',
                                        width: 28,
                                        height: 28,
                                        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Çıkış Yap',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'Oturumu sonlandır',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // İçerik
                              Container(
                                padding: const EdgeInsets.all(24),
                                color: Colors.white,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Uyarı kutusu
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.red[50],
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.red[200]!),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.info_outline, color: Colors.red[700], size: 20),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'Çıkış yapmak istediğinize emin misiniz?',
                                              style: TextStyle(
                                                fontSize: 13,
                                                height: 1.3,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Butonlar
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(20),
                                    bottomRight: Radius.circular(20),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          side: BorderSide(color: Colors.grey[400]!),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: const Text(
                                          'İptal',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFFF6B6B),
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: const Text(
                                          'Çıkış Yap',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                    
                    if (confirm == true && mounted) {
                      try {
                        await FirebaseAuth.instance.signOut();
                        // Çıkış yaptıktan sonra login ekranına yönlendir ve tüm stack'i temizle
                        if (mounted) {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            '/',
                            (route) => false,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Çıkış yapılırken hata oluştu: $e')),
                          );
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: SvgPicture.asset(
                    'assets/icons/sign-out-alt.svg',
                    width: 20,
                    height: 20,
                    colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                  ),
                  label: const Text(
                    'Çıkış Yap',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildInfoRow(String svgIcon, String label, String value) {
    return Row(
      children: [
        SvgPicture.asset(
          'assets/icons/$svgIcon',
          width: 24,
          height: 24,
          colorFilter: const ColorFilter.mode(Colors.blue, BlendMode.srcIn),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildJoinedEvents() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('events')
          .where('eventStatus', isEqualTo: 'active')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 255, 255, 255),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'Henüz katıldığınız etkinlik yok',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          );
        }

        // Silinen etkinlikleri filtrele
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _filterValidJoinedEvents(snapshot.data!.docs, userId),
          builder: (context, validSnapshot) {
            if (!validSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final validEvents = validSnapshot.data!;

            if (validEvents.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 255, 255, 255),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Henüz katıldığınız etkinlik yok',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: validEvents.length,
              itemBuilder: (context, index) {
                final eventData = validEvents[index];
                return _buildSimpleEventCard(
                  eventData['eventId'],
                  eventData['eventTitle'],
                  eventData['eventDate'],
                  eventData['status'],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _filterValidJoinedEvents(
      List<QueryDocumentSnapshot> userEvents, String userId) async {
    final validEvents = <Map<String, dynamic>>[];

    for (var userEventDoc in userEvents) {
      final userEventData = userEventDoc.data() as Map<String, dynamic>;
      final eventId = userEventDoc.id;

      // Event'in gerçekten var olup olmadığını kontrol et
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get();

      if (eventDoc.exists) {
        // Event varsa, gerçekten participants'ta mı kontrol et
        final participantDoc = await FirebaseFirestore.instance
            .collection('events')
            .doc(eventId)
            .collection('participants')
            .doc(userId)
            .get();

        if (participantDoc.exists) {
          // Gerçekten katılmışsa listeye ekle
          final eventData = eventDoc.data() as Map<String, dynamic>;
          validEvents.add({
            'eventId': eventId,
            'eventTitle': userEventData['eventTitle'] ?? 'Etkinlik',
            'eventDate': userEventData['eventDate'],
            'status': eventData['status'] ?? 'active',
          });
        } else {
          // Participants'ta yoksa users/{uid}/events'ten sil (yanlışlıkla eklenmiş)
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('events')
              .doc(eventId)
              .delete();
        }
      } else {
        // Event silinmişse users/{uid}/events'ten de sil
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('events')
            .doc(eventId)
            .delete();
      }
    }

    return validEvents;
  }

  Widget _buildSimpleEventCard(String eventId, String title, Timestamp? date, String? status) {
    final isCancelled = status == 'cancelled';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () async {
          // Event detayını göstermek için asıl event'i getir
          final eventDoc = await FirebaseFirestore.instance
              .collection('events')
              .doc(eventId)
              .get();
          
          if (eventDoc.exists && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventDetailScreen(
                  event: eventDoc,
                ),
              ),
            );
          }
        },
        child: Card(
          elevation: 2,
          color: isCancelled ? Colors.orange[50] : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isCancelled ? BorderSide(color: Colors.orange.shade200, width: 2) : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Tarih kutusu
                if (date != null)
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${date.toDate().day}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[700],
                          ),
                        ),
                        Text(
                          _getMonthName(date.toDate().month),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 16),
                // Etkinlik bilgileri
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
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                decoration: isCancelled ? TextDecoration.lineThrough : null,
                                color: isCancelled ? Colors.grey : null,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCancelled)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'İPTAL',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Ok ikonu
                Icon(Icons.chevron_right, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedEvents() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collectionGroup('participants')
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'Geçmiş etkinlik yok',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          );
        }

        final participantDocs = snapshot.data!.docs;
        
        return FutureBuilder<List<DocumentSnapshot>>(
          future: _getEventsFromParticipants(participantDocs),
          builder: (context, eventSnapshot) {
            if (!eventSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final events = eventSnapshot.data!
                .where((doc) {
                  final data = doc.data() as Map<String, dynamic>?;
                  if (data == null) return false;
                  
                  // Tarihi geçmiş veya completed olanları göster
                  final status = data['status'] ?? 'active';
                  if (status == 'completed') return true;
                  
                  final date = (data['date'] as Timestamp?)?.toDate();
                  return date != null && date.isBefore(DateTime.now());
                })
                .toList();

            if (events.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Geçmiş etkinlik yok',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              );
            }

            return SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: events.length,
                itemBuilder: (context, index) {
                  final doc = events[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _buildEventCard(doc, data, isCompleted: true);
                },
              ),
            );
          },
        );
      },
    );
  }

  Future<List<DocumentSnapshot>> _filterJoinedEvents(List<QueryDocumentSnapshot> allEvents, String userId) async {
    final joinedEvents = <DocumentSnapshot>[];

    for (var eventDoc in allEvents) {
      final data = eventDoc.data() as Map<String, dynamic>;
      
      // Status kontrolü - iptal edilmiş veya tamamlanmış etkinlikleri gösterme
      final status = data['status'] ?? 'active';
      if (status != 'active') continue;
      
      // 1. Kullanıcı etkinliği oluşturmuş mu?
      if (data['createdByUid'] == userId) {
        joinedEvents.add(eventDoc);
        continue;
      }

      // 2. Kullanıcı participants'ta mı?
      final participantDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventDoc.id)
          .collection('participants')
          .doc(userId)
          .get();

      if (participantDoc.exists) {
        joinedEvents.add(eventDoc);
      }
    }

    return joinedEvents;
  }

  Future<List<DocumentSnapshot>> _getEventsFromParticipants(List<QueryDocumentSnapshot> participantDocs) async {
    if (participantDocs.isEmpty) return [];
    
    final eventIds = <String>{};
    
    for (var doc in participantDocs) {
      // collectionGroup'tan gelen path: events/{eventId}/participants/{userId}
      // Parent path'i parse ediyoruz
      final pathSegments = doc.reference.path.split('/');
      if (pathSegments.length >= 2) {
        final eventId = pathSegments[pathSegments.length - 3]; // events/{eventId}/participants
        eventIds.add(eventId);
      }
    }

    if (eventIds.isEmpty) return [];

    final events = await Future.wait(
      eventIds.map((eventId) => 
        FirebaseFirestore.instance.collection('events').doc(eventId).get()
      ),
    );

    return events.where((doc) => doc.exists).toList();
  }

  Widget _buildInvitedEvents() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('invitedEvents')
          .orderBy('invitedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.mail_outline, size: 40, color: Colors.orange[300]),
                  const SizedBox(height: 8),
                  Text(
                    'Davet edildiğiniz etkinlik yok',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }

        // Silinen etkinlikleri filtrele
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _filterValidInvitedEvents(snapshot.data!.docs, userId),
          builder: (context, validSnapshot) {
            if (!validSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final validEvents = validSnapshot.data!;

            if (validEvents.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.mail_outline, size: 40, color: Colors.orange[300]),
                      const SizedBox(height: 8),
                      Text(
                        'Davet edildiğiniz etkinlik yok',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: validEvents.length,
              itemBuilder: (context, index) {
                final eventData = validEvents[index];
                return _buildInvitedEventCard(
                  eventData['eventId'],
                  eventData['eventTitle'],
                  eventData['eventDate'],
                  eventData['inviteCode'],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _filterValidInvitedEvents(
      List<QueryDocumentSnapshot> invitedEvents, String userId) async {
    final validEvents = <Map<String, dynamic>>[];

    for (var invitedEventDoc in invitedEvents) {
      final invitedData = invitedEventDoc.data() as Map<String, dynamic>;
      final eventId = invitedEventDoc.id;

      // Event'in gerçekten var olup olmadığını kontrol et
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get();

      if (eventDoc.exists) {
        // Event varsa listeye ekle
        validEvents.add({
          'eventId': eventId,
          'eventTitle': invitedData['eventTitle'] ?? 'Etkinlik',
          'eventDate': invitedData['eventDate'],
          'inviteCode': invitedData['inviteCode'] ?? '',
        });
      } else {
        // Event silinmişse invitedEvents'ten de sil
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('invitedEvents')
            .doc(eventId)
            .delete();
      }
    }

    return validEvents;
  }

  Widget _buildInvitedEventCard(String eventId, String title, Timestamp? date, String inviteCode) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () async {
          // Event detayını göstermek için asıl event'i getir
          final eventDoc = await FirebaseFirestore.instance
              .collection('events')
              .doc(eventId)
              .get();
          
          if (eventDoc.exists && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventDetailScreen(
                  event: eventDoc,
                ),
              ),
            );
          } else if (mounted) {
            // Etkinlik silinmişse invitedEvents'ten de sil
            final userId = FirebaseAuth.instance.currentUser?.uid;
            if (userId != null) {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .collection('invitedEvents')
                  .doc(eventId)
                  .delete();
            }
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Bu etkinlik artık mevcut değil')),
            );
          }
        },
        child: Card(
          elevation: 2,
          color: Colors.orange[50],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.orange.shade200, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // İkon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.mail,
                    size: 30,
                    color: Colors.orange[700],
                  ),
                ),
                const SizedBox(width: 16),
                // Etkinlik bilgileri
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (date != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${date.toDate().day}.${date.toDate().month}.${date.toDate().year}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Ok ikonu
                Icon(Icons.chevron_right, color: Colors.orange[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(DocumentSnapshot doc, Map<String, dynamic> data, {bool isCompleted = false}) {
    final title = data['title'] ?? 'Başlık Yok';
    final imageUrl = data['imageUrl'] ?? data['image'] ?? '';
    final date = data['date'];

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailScreen(event: doc as QueryDocumentSnapshot),
          ),
        );
      },
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Görsel
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 80,
                          color: Colors.grey[300],
                          child: const Icon(Icons.image, size: 40),
                        );
                      },
                    )
                  : Container(
                      height: 80,
                      color: Colors.grey[300],
                      child: const Icon(Icons.event, size: 40),
                    ),
            ),
            // Bilgiler
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isCompleted ? Colors.grey : Colors.black87,
                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatDate(date),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Etkinlik liste kartı (katıldığım etkinlikler için)
  Widget _buildEventListCard(
      QueryDocumentSnapshot doc, Map<String, dynamic> data) {
    final eventDate = (data['date'] as Timestamp).toDate();
    final location = data['location'] ?? 'Konum belirtilmemiş';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(event: doc),
            ),
          );
        },
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Tarih kutusu
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${eventDate.day}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[700],
                        ),
                      ),
                      Text(
                        _getMonthName(eventDate.month),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Etkinlik bilgileri
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['title'] ?? 'Başlıksız',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Ok ikonu
                Icon(Icons.chevron_right, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
    ];
    return months[month - 1];
  }
}

