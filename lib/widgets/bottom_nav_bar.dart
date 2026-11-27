import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../screens/admin_panel_screen.dart';
import '../screens/event_list_screen.dart';
import '../screens/profile_screen.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      selectedItemColor: Colors.blue,
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      items: [
        BottomNavigationBarItem(
          icon: SvgPicture.asset(
            'assets/icons/monitor-sun.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              currentIndex == 0 ? Colors.blue : Colors.grey,
              BlendMode.srcIn,
            ),
          ),
          label: 'Yönetim',
        ),
        BottomNavigationBarItem(
          icon: SvgPicture.asset(
            'assets/icons/calendar-star.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              currentIndex == 1 ? Colors.blue : Colors.grey,
              BlendMode.srcIn,
            ),
          ),
          label: 'Etkinlikler',
        ),
        BottomNavigationBarItem(
          icon: SvgPicture.asset(
            'assets/icons/user.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              currentIndex == 2 ? Colors.blue : Colors.grey,
              BlendMode.srcIn,
            ),
          ),
          label: 'Profil',
        ),
      ],
      onTap: (index) {
        // Aynı sayfadaysak hiçbir şey yapma
        if (index == currentIndex) return;

        // Sayfalar arası geçiş - pushReplacement yerine Navigator stack'i temizle
        Widget destination;
        switch (index) {
          case 0:
            destination = const AdminPanelScreen();
            break;
          case 1:
            destination = const EventListScreen();
            break;
          case 2:
            destination = const ProfileScreen();
            break;
          default:
            return;
        }

        // Mevcut sayfayı kaldırıp yenisini ekle (geri butonu çıkmasın)
        Navigator.pushAndRemoveUntil(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => destination,
            transitionDuration: const Duration(milliseconds: 200),
            reverseTransitionDuration: const Duration(milliseconds: 200),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
          (route) => false, // Tüm önceki sayfaları temizle
        );
      },
    );
  }
}
