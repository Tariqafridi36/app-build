import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/widgets/app_bar.dart';
import 'package:mobile/widgets/list_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingRequestsScreen extends StatefulWidget {
  const PendingRequestsScreen({Key? key}) : super(key: key);

  @override
  State<PendingRequestsScreen> createState() => _PendingRequestsScreenState();
}

class _PendingRequestsScreenState extends State<PendingRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ✅ Preferred Users
  List<dynamic> preferredUsers = [];

  bool isLoadingPreferred = true;

  // ✅ Favorites Users
  List<Map<String, dynamic>> pendingUsers = [];
  bool isLoadingPending = true;

  // ✅ Pagination
  int currentPagePreferred = 1;
  int currentPagePending = 1;
  int currentPageReceive = 1;
  final int limit = 8;

  bool hasMorePreferred = true;
  bool hasMorePending = true;

  bool isLoadingMorePreferred = false;
  bool isLoadingMorePending = false;

  final ScrollController _preferredScrollController = ScrollController();
  final ScrollController _pendingScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchPreferredUsers();
    fetchSentRequests(currentPagePending);

    /// ✅ Pagination listeners
    _preferredScrollController.addListener(() {
      if (_preferredScrollController.position.pixels >=
              _preferredScrollController.position.maxScrollExtent - 200 &&
          !isLoadingMorePreferred &&
          hasMorePreferred) {
        _fetchMorePreferredUsers();
      }
    });

    _pendingScrollController.addListener(() {
      if (_pendingScrollController.position.pixels >=
              _pendingScrollController.position.maxScrollExtent - 200 &&
          !isLoadingMorePending &&
          hasMorePending) {
        _fetchMoreFavoriteUsers();
      }
    });
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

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
      requestType: "sent",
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

  Future<List<Map<String, dynamic>>> fetchSentRequests(int page) async {
    await Future.delayed(const Duration(seconds: 1));

    final token = await _getToken();
    final response = await UserService.getMyPendingRequests(
      token: token,
      page: currentPageReceive,
      pageSize: limit,
      requestType: "sent",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']?['records'] ?? [];
      final List<Map<String, dynamic>> parsedRecords =
          List<Map<String, dynamic>>.from(records);

      return parsedRecords;
    } else {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchReceiveRequests(int page) async {
    await Future.delayed(const Duration(seconds: 1));

    final token = await _getToken();
    final response = await UserService.getMyPendingRequests(
      token: token,
      page: currentPagePending,
      pageSize: limit,
      requestType: "receive",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']?['records'] ?? [];
      final List<Map<String, dynamic>> parsedRecords =
          List<Map<String, dynamic>>.from(records);

      return parsedRecords;
    } else {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchVisitorRequests(int page) async {
    await Future.delayed(const Duration(seconds: 1));

    final token = await _getToken();
    final response = await UserService.getMyPendingRequests(
      token: token,
      page: currentPagePending,
      pageSize: limit,
      requestType: "visit",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']?['records'] ?? [];
      final List<Map<String, dynamic>> parsedRecords =
          List<Map<String, dynamic>>.from(records);

      return parsedRecords;
    } else {
      return [];
    }
  }

  // Simulate API for pagination
  Future<List<Map<String, dynamic>>> fetchPendingRequests2(int page) async {
    await Future.delayed(const Duration(seconds: 1)); // simulate delay
    return List.generate(10, (i) {
      return {
        "id": "req-$page-$i",
        "name": "Pending User $i",
        "createdAt": DateTime.now()
            .subtract(Duration(days: i))
            .toIso8601String(),
        "biodata": {
          "city": "Dubai",
          "age": 25 + i,
          "profilePhoto": "https://i.pravatar.cc/150?img=${i + page}",
        },
      };
    });
  }

  Future<void> _fetchMoreFavoriteUsers() async {
    if (!hasMorePending) return;
    setState(() => isLoadingMorePending = true);
    currentPagePending++;

    final token = await _getToken();
    final response = await UserService.getUsers(
      token,
      currentPagePending,
      limit,
      "fav",
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newRecords = data['data']?['records'] ?? [];

      setState(() {
        pendingUsers.addAll(newRecords);
        hasMorePending = newRecords.length == limit;
      });
    }

    setState(() => isLoadingMorePending = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _preferredScrollController.dispose();
    _pendingScrollController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> fetchPendingFromMe(int page) async {
    await Future.delayed(const Duration(seconds: 1));
    return List.generate(10, (i) {
      return {
        "id": "sent-$page-$i",
        "name": "Sent User $i",
        "createdAt": DateTime.now()
            .subtract(Duration(hours: i))
            .toIso8601String(),
        "biodata": {
          "city": "Abu Dhabi",
          "age": 22 + i,
          "profilePhoto": "https://i.pravatar.cc/150?img=${i + 20}",
        },
      };
    });
  }

  Future<List<Map<String, dynamic>>> fetchPreferredUsers(int page) async {
    await Future.delayed(const Duration(seconds: 1));
    return List.generate(10, (i) {
      return {
        "id": "pref-$page-$i",
        "name": "Preferred User $i",
        "createdAt": DateTime.now()
            .subtract(Duration(minutes: i * 2))
            .toIso8601String(),
        "biodata": {
          "city": "Sharjah",
          "age": 28 + i,
          "profilePhoto": "https://i.pravatar.cc/150?img=${i + 40}",
        },
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            CustomCollapsibleAppBar(
              title: "Connect",
              subtitle: "Connect & Stay in Touch",
              expandedHeight: 120,
              bottom: TabBar(
                controller: _tabController,
                // labelColor: Colors.white,
                indicatorColor: Colors.white,
                tabs: const [
                  Tab(text: "Sent"),
                  Tab(text: "Receive"),
                  Tab(text: "Visitor"),
                ],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              UserListView(fetchUsers: fetchSentRequests, showActions: false),
              UserListView(fetchUsers: fetchReceiveRequests, showActions: true),
              UserListView(
                fetchUsers: fetchVisitorRequests,
                showActions: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
