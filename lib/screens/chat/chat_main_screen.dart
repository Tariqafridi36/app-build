import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/screens/chat/accepted_users.dart';
import 'package:mobile/screens/chat/chat_screen.dart';
import 'package:mobile/widgets/app_bar_default.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MainChatScreen extends StatefulWidget {
  const MainChatScreen({super.key});

  @override
  State<MainChatScreen> createState() => _MainChatScreenState();
}

class _MainChatScreenState extends State<MainChatScreen> {
  List<dynamic> acceptedUsers = [];
  bool isLoading = true;
  String loggedInUserPhoto = "";
  List<Map<String, dynamic>> recentChats = [];

  @override
  void initState() {
    super.initState();
    fetchAcceptedUsers();
  }

  Future<void> fetchAcceptedUsers() async {
    setState(() => isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final response = await UserService.getMyRequests(
      requestType: "accepted",
      token: token,
      page: 1,
      pageSize: 10,
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      final rows = body['data'] != null ? body['data']["records"] as List : [];

      // extract only requester info
      final List<dynamic> requesters = rows
          .map((item) => item)
          .where((r) => r != null)
          .toList();

      setState(() {
        loggedInUserPhoto = body['data'] != null
            ? body['data']["loggedInUserPhoto"]
            : "";
        acceptedUsers = requesters;
      });
    }

    setState(() => isLoading = false);
  }

  void openChat(Map<String, dynamic> user) async {
    if (user.isEmpty) return;

    final userId = user?["receiverId"] != null
        ? user["receiverId"]
        : user["requesterId"];
    final userName = user?["receiverName"] != null
        ? user["receiverName"]
        : user["requesterName"];
    final userPhoto = user?["receiverPhoto"] != null
        ? user["receiverPhoto"]
        : user["requesterPhoto"];
    final isOnline = user?["online"] != null ? user["online"] : user["online"];

    // ✅ Show bottom sheet chat
    final messageSent = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // for rounded corners
      builder: (context) {
        return ChatModal(
          userId: userId,
          userName: userName,
          userPhoto: userPhoto != null ? userPhoto["data"] : "",
          isOnline: isOnline,
          loggedInUserPhoto: loggedInUserPhoto,
        );
      },
    );

    // ✅ If a message was sent, update recentChats
    if (messageSent != null && messageSent.isNotEmpty) {
      setState(() {
        // remove if already exists (to move top)
        recentChats.removeWhere((u) => u['id'] == user['id']);

        // add new recent chat at top
        recentChats.insert(0, {
          ...user,
          'lastMessage': messageSent,
          'lastMessageTime': DateTime.now().toString(),
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(title: "Chat", subtitle: "Chat & Stay Connected"),
      body: Column(
        children: [
          // ✅ HORIZONTAL accepted users list
          AcceptedUsersList(acceptedUsers: acceptedUsers, onUserTap: openChat),

          const Divider(height: 1),

          // ✅ RECENT CHATS (Vertical List)
          Expanded(
            child: recentChats.isEmpty
                ? const Center(
                    child: Text(
                      "No recent chats",
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: recentChats.length,
                    itemBuilder: (context, index) {
                      final chat = recentChats[index];
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.grey.shade200,
                          child: chat['photo'] == null
                              ? const Icon(Icons.person, color: Colors.grey)
                              : Image.network(chat['photo']),
                        ),
                        title: Text(chat['name']),
                        subtitle: Text(
                          chat['lastMessage'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          _formatTime(chat['lastMessageTime']),
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () => openChat(chat),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String? timeString) {
    if (timeString == null) return '';
    final dateTime = DateTime.parse(timeString);
    return "${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}";
  }
}
