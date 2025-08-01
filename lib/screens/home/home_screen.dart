import 'package:flutter/material.dart';
import 'package:mobile/core/services/socket_service.dart';
import 'package:mobile/screens/chat/chat_main_screen.dart';
import 'package:mobile/screens/user/pending_requests.dart';
import 'package:mobile/screens/user/requests.dart';
import '../search/search_screen.dart';
import '../profile/profile_screen.dart';
import '../user/user_list.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  static GlobalKey favoriteIconKey = GlobalKey();

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    UserListScreen(),
    PendingRequestsScreen(),
    SearchScreen(title: 'Search'),
    MainChatScreen(),
    ProfileScreen(title: 'Profile'),
  ];

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedItemColor:
            Colors.black, // Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontSize: 10),
        items: [
          BottomNavigationBarItem(
            // Icon(FontAwesomeIcons.solidComment)
            icon: Icon(
              _currentIndex == 0 ? Icons.explore : Icons.explore_outlined,
            ),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _currentIndex == 1 ? Icons.favorite : Icons.favorite_border,
              key: HomeScreen.favoriteIconKey,
            ),
            label: 'Favorite',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _currentIndex == 2 ? Icons.search : Icons.search_outlined,
            ),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              size: 20,
              _currentIndex == 3
                  ? FontAwesomeIcons.solidComment
                  : FontAwesomeIcons.comment,
            ),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _currentIndex == 4 ? Icons.person : Icons.person_outline,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
