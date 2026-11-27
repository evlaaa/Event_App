import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EventDetailScreen extends StatefulWidget {
  final DocumentSnapshot event;
  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool isJoining = false;
  bool hasJoined = false;
  String? inviteCode;
  String? creatorName;

  @override
  void initState() {
    super.initState();
    checkIfJoined();
    loadInviteCode();
    loadCreatorName();
  }

  Future<void> loadCreatorName() async {
    final data = widget.event.data() as Map<String, dynamic>;
    final createdByUid = data['createdByUid'];
    
    if (createdByUid == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(createdByUid)
          .get();
      
      if (userDoc.exists && mounted) {
        final userData = userDoc.data();
        final firstName = userData?['firstName'] ?? '';
        final lastName = userData?['lastName'] ?? '';
        setState(() {
          creatorName = '$firstName $lastName'.trim();
          if (creatorName!.isEmpty) {
            creatorName = userData?['displayName'] ?? 'Bilinmeyen';
          }
        });
      }
    } catch (e) {
      // Hata durumunda varsayılan değer
    }
  }

  Future<void> loadInviteCode() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('invitedEvents')
          .doc(widget.event.id)
          .get();
      
      if (doc.exists && mounted) {
        setState(() {
          inviteCode = doc.data()?['inviteCode'] as String?;
        });
      }
    } catch (e) {
      // Hata yok sayılabilir
    }
  }

  Future<void> checkIfJoined() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.event.id)
          .collection('participants')
          .doc(userId)
          .get();
      
      if (mounted) {
        setState(() {
          hasJoined = doc.exists;
        });
      }
    } catch (e) {
      // Hata yok sayılabilir
    }
  }

  String formatDate(dynamic date) {
    try {
      if (date is Timestamp) {
        final dt = date.toDate();
        return 'Tarih: ${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
      } else if (date is String) {
        return 'Tarih: $date';
      }
      return 'Tarih belirtilmemiş';
    } catch (e) {
      return 'Tarih belirtilmemiş';
    }
  }

  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> handleJoinEvent() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage('Lütfen giriş yapın', isError: true);
      return;
    }

    setState(() => isJoining = true);

    try {
      if (hasJoined) {
        // Katılımdan ayrıl - her iki koleksiyondan da sil
        final batch = FirebaseFirestore.instance.batch();
        
        // events/{eventId}/participants/{userId} sil
        batch.delete(
          FirebaseFirestore.instance
              .collection('events')
              .doc(widget.event.id)
              .collection('participants')
              .doc(user.uid),
        );
        
        // users/{userId}/events/{eventId} sil
        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('events')
              .doc(widget.event.id),
        );
        
        await batch.commit();
        
        showMessage('Etkinlikten ayrıldınız');
        setState(() => hasJoined = false);
      } else {
        // Etkinliğe katıl - her iki koleksiyona da yaz
        final batch = FirebaseFirestore.instance.batch();
        final joinData = {
          'userId': user.uid,
          'userEmail': user.email,
          'userName': user.displayName ?? 'Kullanıcı',
          'joinedAt': Timestamp.now(),
        };
        
        // events/{eventId}/participants/{userId} yaz
        batch.set(
          FirebaseFirestore.instance
              .collection('events')
              .doc(widget.event.id)
              .collection('participants')
              .doc(user.uid),
          joinData,
        );
        
        // users/{userId}/events/{eventId} yaz
        batch.set(
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('events')
              .doc(widget.event.id),
          {
            ...joinData,
            'eventTitle': (widget.event.data() as Map<String, dynamic>)['title'],
            'eventDate': (widget.event.data() as Map<String, dynamic>)['date'],
            'eventStatus': 'active',
          },
        );
        
        // Davet edilen listesinden sil (varsa)
        batch.delete(
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('invitedEvents')
              .doc(widget.event.id),
        );
        
        await batch.commit();
        
        showMessage('Etkinliğe katıldınız! 🎉');
        setState(() => hasJoined = true);
      }
    } catch (e) {
      showMessage('Bir hata oluştu: $e', isError: true);
    } finally {
      setState(() => isJoining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.event.data() as Map<String, dynamic>;
    final title = data['title'] ?? 'Başlık Yok';
    final description = data['description'] ?? 'Açıklama yok';
    final imageUrl = data['imageUrl'] ?? data['image'] ?? '';
    final date = data['date'];
    final createdByUid = data['createdByUid'];
    final visibility = data['visibility'] ?? 'public';
    final eventInviteCode = data['inviteCode']; // Etkinliğin kendi davet kodu
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isCreator = currentUserId == createdByUid;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: SvgPicture.asset(
            'assets/icons/angle-left.svg',
            width: 24,
            height: 24,
            colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Etkinlik Detayı'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Etkinlik görseli
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                width: double.infinity,
                height: 250,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    height: 250,
                    color: Colors.grey[300],
                    child: const Icon(Icons.broken_image, size: 80),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    width: double.infinity,
                    height: 250,
                    color: Colors.grey[200],
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
              )
            else
              Container(
                width: double.infinity,
                height: 250,
                color: Colors.grey[300],
                child: const Icon(Icons.event, size: 80),
              ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Başlık
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Tarih
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/calendar.svg',
                        width: 18,
                        height: 18,
                        colorFilter: ColorFilter.mode(Colors.grey[700]!, BlendMode.srcIn),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatDate(date),
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                  
                  // Saat (varsa)
                  if (data['time'] != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/clock-three.svg',
                          width: 18,
                          height: 18,
                          colorFilter: ColorFilter.mode(Colors.grey[700]!, BlendMode.srcIn),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          data['time'],
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                  
                  // Süre (varsa)
                  if (data['duration'] != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/hourglass-end.svg',
                          width: 18,
                          height: 18,
                          colorFilter: ColorFilter.mode(Colors.grey[700]!, BlendMode.srcIn),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          data['duration'],
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  
                  // Oluşturan
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/user.svg',
                        width: 18,
                        height: 18,
                        colorFilter: ColorFilter.mode(Colors.grey[700]!, BlendMode.srcIn),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Oluşturan: ${creatorName ?? "Yükleniyor..."}',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // Katılımcı sayısı
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('events')
                        .doc(widget.event.id)
                        .collection('participants')
                        .snapshots(),
                    builder: (context, snapshot) {
                      final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                      return Row(
                        children: [
                          SvgPicture.asset(
                            'assets/icons/people-line.svg',
                            width: 18,
                            height: 18,
                            colorFilter: ColorFilter.mode(Colors.grey[700]!, BlendMode.srcIn),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Katılımcılar: $count kişi katılıyor',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  
                  // Davet Kodu - Oluşturan için (private etkinlikse)
                  if (isCreator && visibility == 'private' && eventInviteCode != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.key, color: Colors.blue[700], size: 24),
                              const SizedBox(width: 8),
                              const Text(
                                'Davet Kodu (Özel Etkinlik)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    eventInviteCode,
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 4,
                                      fontFamily: 'monospace',
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.copy),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: eventInviteCode));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Davet kodu kopyalandı! 📋'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.blue[700],
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Bu kodu paylaşarak diğer kullanıcıların etkinliğe katılmasını sağlayabilirsiniz.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  
                  // Davet Kodu - Davet edilen kullanıcı için
                  if (!isCreator && inviteCode != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.mail, color: Colors.orange[700], size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Bu etkinliğe davet edildiniz',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Davet Kodu: $inviteCode',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                    fontFamily: 'monospace',
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  
                  // Açıklama
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 30),
                  
                  // Katıl butonu
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: isJoining ? null : handleJoinEvent,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7CB9E8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: isJoining
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              hasJoined ? 'Katılımdan Ayrıl' : 'Katıl',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Katılımcı Listesi
                  _buildParticipantsList(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .doc(widget.event.id)
          .collection('participants')
          .orderBy('joinedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final participants = snapshot.data!.docs;
        
        if (participants.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.people_outline, color: Colors.grey[600], size: 20),
                const SizedBox(width: 12),
                Text(
                  'Henüz kimse katılmadı',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.people, color: Colors.blue[700], size: 24),
                    const SizedBox(width: 12),
                    Text(
                      'Katılımcılar (${participants.length})',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[700],
                      ),
                    ),
                  ],
                ),
              ),
              // Katılımcı listesi
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: participants.length,
                separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[300]),
                itemBuilder: (context, index) {
                  final participant = participants[index].data() as Map<String, dynamic>;
                  final userName = participant['userName'] ?? 'Kullanıcı';
                  final joinedAt = (participant['joinedAt'] as Timestamp?)?.toDate();
                  final timeAgo = joinedAt != null ? _getTimeAgo(joinedAt) : '';

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue[100],
                      child: Text(
                        userName.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: timeAgo.isNotEmpty
                        ? Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          )
                        : null,
                    trailing: Icon(
                      Icons.check_circle,
                      color: Colors.green[400],
                      size: 20,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} gün önce katıldı';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} saat önce katıldı';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} dakika önce katıldı';
    } else {
      return 'Az önce katıldı';
    }
  }
}
