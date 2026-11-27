import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/event_model.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();
  final imageController = TextEditingController();
  final durationController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  TimeOfDay? selectedTime;
  String visibility = 'public';
  String? generatedInviteCode;
  bool isCreating = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    locationController.dispose();
    imageController.dispose();
    durationController.dispose();
    super.dispose();
  }

  Future<void> createEvent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isCreating = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Kullanıcı oturumu bulunamadı');
      }

      // Event oluştur
      final eventData = {
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'location': locationController.text.trim(),
        'imageUrl': imageController.text.trim(),
        'date': Timestamp.fromDate(selectedDate),
        if (selectedTime != null) 'time': '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}',
        if (durationController.text.trim().isNotEmpty) 'duration': durationController.text.trim(),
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

      // Kullanıcının events koleksiyonuna da ekle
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
        'eventTitle': titleController.text.trim(),
        'eventDate': Timestamp.fromDate(selectedDate),
        'eventStatus': 'active',
        'isCreator': true,
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              visibility == 'private'
                  ? 'Özel etkinlik oluşturuldu! Davet Kodu: $generatedInviteCode 🎉'
                  : 'Etkinlik oluşturuldu! 🎉',
            ),
            duration: const Duration(seconds: 4),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text(
          'Yeni Etkinlik Oluştur',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık
                const Text(
                  'Başlık',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: titleController,
                  decoration: InputDecoration(
                    hintText: 'Etkinlik başlığını girin',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7CB9E8), width: 2),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Lütfen başlık girin';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Açıklama
                const Text(
                  'Açıklama',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: descriptionController,
                  decoration: InputDecoration(
                    hintText: 'Etkinlik açıklaması',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7CB9E8), width: 2),
                    ),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 20),

                // Konum
                const Text(
                  'Konum',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: locationController,
                  decoration: InputDecoration(
                    hintText: 'Etkinlik konumu',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.asset(
                        'assets/icons/marker.svg',
                        width: 24,
                        height: 24,
                        colorFilter: const ColorFilter.mode(Color(0xFF7CB9E8), BlendMode.srcIn),
                      ),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7CB9E8), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Görsel URL
                const Text(
                  'Görsel URL',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: imageController,
                  decoration: InputDecoration(
                    hintText: 'Görsel URL (opsiyonel)',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.asset(
                        'assets/icons/link.svg',
                        width: 24,
                        height: 24,
                        colorFilter: const ColorFilter.mode(Color(0xFF7CB9E8), BlendMode.srcIn),
                      ),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7CB9E8), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Tarih seçimi
                const Text(
                  'Tarih',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() => selectedDate = date);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/calendar.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(Color(0xFF7CB9E8), BlendMode.srcIn),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${selectedDate.day.toString().padLeft(2, '0')}.${selectedDate.month.toString().padLeft(2, '0')}.${selectedDate.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Saat seçimi (opsiyonel)
                const Text(
                  'Saat (opsiyonel)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime ?? TimeOfDay.now(),
                    );
                    if (time != null) {
                      setState(() => selectedTime = time);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/clock-three.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(Color(0xFF7CB9E8), BlendMode.srcIn),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          selectedTime != null
                              ? '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}'
                              : 'Saat seçin',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: selectedTime != null ? Colors.black87 : Colors.grey[600],
                          ),
                        ),
                        const Spacer(),
                        if (selectedTime != null)
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() => selectedTime = null);
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Süre (opsiyonel)
                const Text(
                  'Süre (opsiyonel)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: durationController,
                  decoration: InputDecoration(
                    hintText: 'Örn: 2 saat, 90 dakika',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.asset(
                        'assets/icons/hourglass-end.svg',
                        width: 24,
                        height: 24,
                        colorFilter: const ColorFilter.mode(Color(0xFF7CB9E8), BlendMode.srcIn),
                      ),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF7CB9E8), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Etkinlik Türü
                const Text(
                  'Etkinlik Türü',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        title: const Text(
                          'Herkese Açık',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: const Text(
                          'Herkes görebilir ve katılabilir',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: 'public',
                        groupValue: visibility,
                        activeColor: const Color(0xFF7CB9E8),
                        onChanged: (value) {
                          setState(() {
                            visibility = value!;
                            generatedInviteCode = null;
                          });
                        },
                      ),
                      const Divider(height: 1),
                      RadioListTile<String>(
                        title: const Text(
                          'Özel (Davet Kodu ile)',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: const Text(
                          'Sadece davet kodu ile erişilebilir',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: 'private',
                        groupValue: visibility,
                        activeColor: const Color(0xFF7CB9E8),
                        onChanged: (value) {
                          setState(() {
                            visibility = value!;
                            generatedInviteCode = EventModel.generateInviteCode();
                          });
                        },
                      ),
                    ],
                  ),
                ),

                // Davet kodu gösterimi
                if (visibility == 'private' && generatedInviteCode != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7CB9E8), Color(0xFF5A9FD4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SvgPicture.asset(
                              'assets/icons/key.svg',
                              width: 24,
                              height: 24,
                              colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Davet Kodu',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: SvgPicture.asset(
                                'assets/icons/copy-alt.svg',
                                width: 24,
                                height: 24,
                                colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                              ),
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
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              generatedInviteCode!,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 6,
                                fontFamily: 'monospace',
                                color: Color(0xFF7CB9E8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Bu kod etkinlik oluşturulduktan sonra katılımcılarla paylaşılabilir.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Oluştur butonu
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isCreating ? null : createEvent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7CB9E8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: isCreating
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Etkinlik Oluştur',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.3,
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
    );
  }
}
