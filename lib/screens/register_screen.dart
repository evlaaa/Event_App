import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_model.dart';
import 'package:flutter_svg/flutter_svg.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final username = TextEditingController();
  final phoneNumber = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final passwordConfirm = TextEditingController();
  bool isLoading = false;

  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> handleRegister() async {
    if (firstName.text.trim().isEmpty || 
        lastName.text.trim().isEmpty || 
        username.text.trim().isEmpty ||
        email.text.trim().isEmpty || 
        password.text.isEmpty || 
        passwordConfirm.text.isEmpty) {
      showMessage('Lütfen tüm zorunlu alanları doldurun', isError: true);
      return;
    }

    if (password.text.length < 6) {
      showMessage('Şifre en az 6 karakter olmalıdır', isError: true);
      return;
    }

    if (password.text != passwordConfirm.text) {
      showMessage('Şifreler eşleşmiyor', isError: true);
      return;
    }

    // Username benzersizlik kontrolü
    final usernameAvailable = await UserModel.isUsernameAvailable(username.text.trim());
    if (!usernameAvailable) {
      showMessage('Bu kullanıcı adı zaten kullanılıyor', isError: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      // Firebase Auth ile kullanıcı oluştur
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      
      final user = cred.user;
      if (user == null) throw Exception('Kullanıcı oluşturulamadı');

      // displayName'i güncelle
      final displayName = '${firstName.text.trim()} ${lastName.text.trim()}';
      await user.updateDisplayName(displayName);

      // Firestore'a kullanıcı bilgilerini kaydet
      final userModel = UserModel(
        uid: user.uid,
        email: email.text.trim(),
        displayName: displayName,
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        username: username.text.trim().toLowerCase(),
        phoneNumber: phoneNumber.text.trim(),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(userModel.toFirestore());

      showMessage('Kayıt başarılı! Giriş yapabilirsiniz 🎉');
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message = 'Bir hata oluştu';
      if (e.code == 'weak-password') {
        message = 'Şifre çok zayıf, daha güçlü bir şifre seçin';
      } else if (e.code == 'email-already-in-use') {
        message = 'Bu email zaten kullanımda';
      } else if (e.code == 'invalid-email') {
        message = 'Geçersiz email formatı';
      }
      showMessage(message, isError: true);
    } catch (e) {
      showMessage('Beklenmeyen bir hata oluştu: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                
                // Üst başlık
                Text(
                  'Etkinlik Uygulaması',
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 40),
                
                // Kayıt ol başlığı
                Text(
                  'Kayıt Ol',
                  style: GoogleFonts.dmSans(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                
                // Alt başlık
                Text(
                  'Aramıza katılın!',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 40),
                
                // İsim input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: firstName,
                    enabled: !isLoading,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'İsim *',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/user.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Soyisim input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: lastName,
                    enabled: !isLoading,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'Soyisim *',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/user.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Kullanıcı adı input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: username,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      hintText: 'Kullanıcı Adı *',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/at.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Telefon numarası input (opsiyonel)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: phoneNumber,
                    enabled: !isLoading,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'Telefon Numarası (opsiyonel)',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/phone-flip.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // E-posta input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      hintText: 'E-posta',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/envelope.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Şifre input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: password,
                    obscureText: true,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      hintText: 'Şifre (min 6 karakter)',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/lock.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Şifre tekrar input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: passwordConfirm,
                    obscureText: true,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      hintText: 'Şifre Tekrar',
                      hintStyle: GoogleFonts.dmSans(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          'assets/icons/lock.svg',
                          width: 24,
                          height: 24,
                          colorFilter: ColorFilter.mode(Colors.blue[400]!, BlendMode.srcIn),
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Kayıt Ol butonu
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7CB9E8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Kayıt Ol',
                            style: GoogleFonts.dmSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Giriş linki
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Zaten bir hesabımız var mı? ',
                      style: GoogleFonts.dmSans(
                        color: Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading ? null : () {
                        Navigator.pop(context);
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Giriş yapın',
                        style: GoogleFonts.dmSans(
                          color: const Color(0xFF7CB9E8),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Alt illüstrasyon
                Image.asset(
                  'assets/pictures/photo1.png',
                  height: 200,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
