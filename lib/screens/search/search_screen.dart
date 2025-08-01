import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:mobile/widgets/app_bar_default.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

class SearchScreen extends StatefulWidget {
  final String title;
  const SearchScreen({super.key, required this.title});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> users = [];
  bool isLoading = false;
  int currentPage = 1;
  final int limit = 10;
  bool hasMoreData = true;
  final GlobalKey cardKey = GlobalKey();
  Timer? _debounce; // <-- debounce timer

  @override
  void initState() {
    super.initState();
    _fetchUsers(""); // Load default 10 users initially
    _searchController.addListener(() {
      final query = _searchController.text.trim();

      // Cancel any existing debounce timer
      if (_debounce?.isActive ?? false) _debounce!.cancel();

      // Start a new debounce
      _debounce = Timer(const Duration(milliseconds: 400), () {
        if (query.isEmpty || query.length < 2) {
          // If <2 chars → load default list
          _fetchUsers("");
        } else {
          // If ≥2 chars → search from API
          _fetchUsers(query);
        }
      });
    });
  }

  Future<void> _fetchUsers(String searchTerm, {bool isLoadMore = false}) async {
    if (!isLoadMore) {
      setState(() {
        isLoading = true;
        currentPage = 1;
        users.clear();
      });
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await UserService.getFilterUsers(
        token,
        currentPage,
        limit,
        searchTerm, // send search term
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newUsers = data['data']['records'] ?? [];

        setState(() {
          if (isLoadMore) {
            users.addAll(newUsers);
          } else {
            users = newUsers;
          }
          hasMoreData =
              newUsers.length == limit; // if less than limit → no more
        });
      }
    } catch (e) {
      debugPrint("Search error: $e");
    }

    if (!isLoadMore) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadMoreUsers() async {
    if (!hasMoreData) return;
    currentPage++;
    await _fetchUsers(_searchController.text.trim(), isLoadMore: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget shimmerItem() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListTile(
        leading: CircleAvatar(radius: 24, backgroundColor: Colors.white),
        title: Container(height: 12, color: Colors.white),
        subtitle: Container(height: 10, color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(
        title: "Search",
        subtitle: "Search & Explore People",
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or city...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),

          // User List
          Expanded(
            child: isLoading
                ? shimmerItem()
                : users.isEmpty
                ? const Center(
                    child: Icon(
                      Icons.people_outline,
                      size: 80,
                      color: Colors.grey,
                    ),
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (scrollInfo) {
                      if (scrollInfo.metrics.pixels >=
                              scrollInfo.metrics.maxScrollExtent - 100 &&
                          hasMoreData) {
                        _loadMoreUsers();
                      }
                      return true;
                    },
                    child: ListView.builder(
                      key: cardKey,
                      padding: const EdgeInsets.all(6),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final photoData = user['biodata']?['profilePhoto'];
                        final photoUrl =
                            (photoData != null &&
                                photoData["data"] != null &&
                                photoData["data"].toString().isNotEmpty)
                            ? '${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${photoData["data"]}'
                            : null;

                        return ListTile(
                          leading: CircleAvatar(
                            radius: 28,
                            backgroundImage: photoUrl != null
                                ? NetworkImage(photoUrl)
                                : null,
                            child: photoUrl == null
                                ? const Icon(
                                    Icons.person,
                                    size: 30,
                                    color: Colors.grey,
                                  )
                                : null,
                          ),
                          title: Text(
                            user['name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          subtitle: Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                user['biodata']?['city'] ?? 'Unknown city',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          trailing: Text(
                            'Online',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          // trailing: const Icon(
                          //   Icons.arrow_forward_ios,
                          //   size: 16,
                          // ),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              barrierColor: Colors.black.withOpacity(0.2),
                              builder: (context) => UserInfoModal(
                                username: user['name'] ?? '',
                                userId: user['id'] ?? '',
                                isRequestReceive: false,
                                isRequestSent: false,
                                requestAcceptedRejectedId: '',
                                reqAcceptedRejected: "",
                                isLoading: false,
                                cardKey: cardKey,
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
    );
  }
}
