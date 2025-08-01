import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserListView extends StatefulWidget {
  final Future<List<Map<String, dynamic>>> Function(int page) fetchUsers;
  final showActions;

  const UserListView({
    Key? key,
    required this.fetchUsers,
    required this.showActions,
  }) : super(key: key);

  @override
  State<UserListView> createState() => _UserListViewState();
}

class _UserListViewState extends State<UserListView> {
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> users = [];
  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMore = true;
  int currentPage = 1;
  String? imageUrl;
  final GlobalKey cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    loadUsers();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 100 &&
          !isLoadingMore &&
          hasMore) {
        loadMore();
      }
    });
  }

  Future<void> loadUsers({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        currentPage = 1;
        users.clear();
        hasMore = true;
      });
    }

    setState(() => isLoading = true);
    final newUsers = await widget.fetchUsers(currentPage);
    setState(() {
      users = newUsers;
      hasMore = newUsers.isNotEmpty;
      isLoading = false;
    });
  }

  Future<void> loadMore() async {
    if (!hasMore) return;

    setState(() => isLoadingMore = true);
    currentPage++;
    final newUsers = await widget.fetchUsers(currentPage);

    setState(() {
      users.addAll(newUsers);
      hasMore = newUsers.isNotEmpty;
      isLoadingMore = false;
    });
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

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> respondToConnectionRequest(
    String status,
    String requestId,
  ) async {
    if (status.isEmpty) return;

    final token = await _getToken();
    try {
      final response = await UserService.acceptRejectConnectionRequest(
        token: token,
        requestId: requestId,
        status: status,
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody["code"] == 2004) {
        setState(() {
          users.removeWhere((user) => user['id'] == requestId);
        });
      }
    } catch (e) {
      print("Error: $e");
    }
  }

  Widget userTile(Map<String, dynamic> user) {
    final biodata = user['biodata'] ?? {};
    final photo = biodata['profilePhoto'];
    String? imageUrl;
    if (photo != null && photo is Map<String, dynamic>) {
      final rawPath = photo['data'];
      if (rawPath != null && rawPath is String) {
        imageUrl =
            "${ApiConstants.baseUrl.replaceAll('/api/v1', "")}/${rawPath.replaceAll("\\", "/")}";
      }
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () async {
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          barrierColor: Colors.black.withOpacity(0.2),
          builder: (context) => UserInfoModal(
            username: user['name'],
            userId: user["userId"],
            isRequestReceive: false,
            isRequestSent: true,
            requestAcceptedRejectedId: '',
            reqAcceptedRejected: '',
            cardKey: GlobalKey(),
          ),
        );
      },

      leading: CircleAvatar(
        radius: 26,
        backgroundColor: Colors.grey.shade300,
        backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
            ? NetworkImage(imageUrl)
            : null,
        child: (imageUrl == null || imageUrl.isEmpty)
            ? const Icon(Icons.person, color: Colors.white, size: 26)
            : null,
      ),

      // ✅ Main title & buttons
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${user['name']} • ${biodata['age'] ?? '20'}",
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              Text(
                _timeAgo(user['createdAt']),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),

          const SizedBox(height: 4),

          // 🔹 Location row
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                biodata['city'] ?? 'Unknown city',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),

          if (widget.showActions) const SizedBox(height: 8),

          if (widget.showActions)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Accept request
                      respondToConnectionRequest('accepted', user["id"]);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      "Accept",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Decline request
                      respondToConnectionRequest('rejected', user["id"]);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      "Decline",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _timeAgo(String? date) {
    if (date == null) return "";
    final createdAt = DateTime.parse(date);
    final diff = DateTime.now().difference(createdAt);

    if (diff.inDays > 0) return "${diff.inDays}d ago";
    if (diff.inHours > 0) return "${diff.inHours}h ago";
    if (diff.inMinutes > 0) return "${diff.inMinutes}m ago";
    return "Just now";
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: 6,
        itemBuilder: (_, __) => shimmerItem(),
      );
    }

    if (users.isEmpty) {
      return const Center(
        child: Icon(Icons.people_outline, size: 80, color: Colors.grey),
      );
    }

    return RefreshIndicator(
      onRefresh: () => loadUsers(refresh: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(8),
        itemCount: users.length + (isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < users.length) {
            return userTile(users[index]);
          } else {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
        },
      ),
    );
  }
}
