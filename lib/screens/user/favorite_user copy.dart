import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile/models/user.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:mobile/widgets/app_bar.dart';
import 'package:mobile/widgets/empty_state.dart';
import 'package:mobile/widgets/user_card.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/widgets/user_card_insta.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class FavoriteUsersScreen extends StatefulWidget {
  const FavoriteUsersScreen({super.key});

  @override
  State<FavoriteUsersScreen> createState() => _FavoriteUsersScreenState();
}

class _FavoriteUsersScreenState extends State<FavoriteUsersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController = TabController(length: 2, vsync: this);

  // ✅ Preferred Users
  List<dynamic> preferredUsers = [];

  bool isLoadingPreferred = true;

  // ✅ Favorites Users
  List<dynamic> favoriteUsers = [];
  bool isLoadingFavorite = true;

  // ✅ Pagination
  int currentPagePreferred = 1;
  int currentPageFavorite = 1;
  final int limit = 8;

  bool hasMorePreferred = true;
  bool hasMoreFavorite = true;

  bool isLoadingMorePreferred = false;
  bool isLoadingMoreFavorite = false;

  final ScrollController _preferredScrollController = ScrollController();
  final ScrollController _favoriteScrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    _fetchPreferredUsers();
    _fetchFavoriteUsers();

    /// ✅ Pagination listeners
    _preferredScrollController.addListener(() {
      if (_preferredScrollController.position.pixels >=
              _preferredScrollController.position.maxScrollExtent - 200 &&
          !isLoadingMorePreferred &&
          hasMorePreferred) {
        _fetchMorePreferredUsers();
      }
    });

    _favoriteScrollController.addListener(() {
      if (_favoriteScrollController.position.pixels >=
              _favoriteScrollController.position.maxScrollExtent - 200 &&
          !isLoadingMoreFavorite &&
          hasMoreFavorite) {
        _fetchMoreFavoriteUsers();
      }
    });
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  /// ✅ Fetch Preferred Users
  Future<void> _fetchPreferredUsers({bool isRefresh = false}) async {
    if (isRefresh) {
      currentPagePreferred = 1;
      preferredUsers.clear();
      hasMorePreferred = true;
    }

    if (!isRefresh) setState(() => isLoadingPreferred = true);

    final token = await _getToken();
    final response = await UserService.getMyPendingRequests(
      token: token,
      page: currentPagePreferred,
      pageSize: limit,
      requestType: "pending",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']?['records'] ?? [];

      setState(() {
        if (isRefresh) {
          preferredUsers = records;
        } else {
          preferredUsers.addAll(records);
        }
        hasMorePreferred = records.length == limit;
      });
    }

    setState(() => isLoadingPreferred = false);
  }

  Future<void> _fetchMorePreferredUsers() async {
    if (!hasMorePreferred) return;
    setState(() => isLoadingMorePreferred = true);
    currentPagePreferred++;

    final token = await _getToken();
    final response = await UserService.getUsers(
      token,
      currentPagePreferred,
      limit,
      "preferred",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newRecords = data['data']?['records'] ?? [];

      setState(() {
        preferredUsers.addAll(newRecords);
        hasMorePreferred = newRecords.length == limit;
      });
    }

    setState(() => isLoadingMorePreferred = false);
  }

  /// ✅ Fetch Favorite Users
  Future<void> _fetchFavoriteUsers({bool isRefresh = false}) async {
    if (isRefresh) {
      currentPageFavorite = 1;
      favoriteUsers.clear();
      hasMoreFavorite = true;
    }

    if (!isRefresh) setState(() => isLoadingFavorite = true);

    final token = await _getToken();
    final response = await UserService.getUsers(
      token,
      currentPageFavorite,
      limit,
      "fav",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']?['records'] ?? [];

      setState(() {
        if (isRefresh) {
          favoriteUsers = records;
        } else {
          favoriteUsers.addAll(records);
        }
        hasMoreFavorite = records.length == limit;
      });
    }

    setState(() => isLoadingFavorite = false);
  }

  Future<void> _fetchMoreFavoriteUsers() async {
    if (!hasMoreFavorite) return;
    setState(() => isLoadingMoreFavorite = true);
    currentPageFavorite++;

    final token = await _getToken();
    final response = await UserService.getUsers(
      token,
      currentPageFavorite,
      limit,
      "fav",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newRecords = data['data']?['records'] ?? [];

      setState(() {
        favoriteUsers.addAll(newRecords);
        hasMoreFavorite = newRecords.length == limit;
      });
    }

    setState(() => isLoadingMoreFavorite = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _preferredScrollController.dispose();
    _favoriteScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          const CustomCollapsibleAppBar(
            title: "Connections",
            subtitle: "Preferred & Favorites",
            expandedHeight: 120,
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: Colors.red,
                labelColor: Colors.black,
                unselectedLabelColor: Colors.grey,
                tabs: const [
                  Tab(text: "Preferred"),
                  Tab(text: "Favorites"),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            /// ✅ Tab 1: Preferred Users
            _buildUserGrid(
              controller: _preferredScrollController,
              users: preferredUsers,
              isLoading: isLoadingPreferred,
              isLoadingMore: isLoadingMorePreferred,
              onRefresh: () async => _fetchPreferredUsers(isRefresh: true),
            ),

            /// ✅ Tab 2: Favorite Users
            _buildUserGrid(
              controller: _favoriteScrollController,
              users: favoriteUsers,
              isLoading: isLoadingFavorite,
              isLoadingMore: isLoadingMoreFavorite,
              onRefresh: () async => _fetchFavoriteUsers(isRefresh: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserGrid({
    required ScrollController controller,
    required List<dynamic> users,
    required bool isLoading,
    required bool isLoadingMore,
    required Future<void> Function() onRefresh,
  }) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (users.isEmpty) return const EmptyState();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: MasonryGridView.count(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final double cardHeight = index.isEven ? 200 : 280;

          return SizedBox(
            height: cardHeight,
            child: UserCard(user: user, cardHeight: cardHeight),
          );
        },
      ),
    );
  }
}

/// ✅ Persistent TabBar
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _TabBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Container(color: Colors.white, child: _tabBar);

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) => false;
}
