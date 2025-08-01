import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/chat_service.dart';
import 'package:mobile/core/services/socket_service.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:intl/intl.dart';

class ChatModal extends StatefulWidget {
  final String userPhoto;
  final String userName;
  final String userId;
  final String loggedInUserPhoto;
  final bool isOnline;

  const ChatModal({
    super.key,
    required this.userPhoto,
    required this.userName,
    required this.userId,
    required this.loggedInUserPhoto,
    this.isOnline = false,
  });

  @override
  State<ChatModal> createState() => _ChatModalState();
}

class _ChatModalState extends State<ChatModal>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  late IO.Socket socket;
  bool _canSend = false;
  bool isLoading = false;
  bool hasMore = true;
  int page = 1;
  final int pageSize = 10;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(() {
      setState(() => _canSend = _messageController.text.trim().isNotEmpty);
    });

    _initSocketListeners();

    _scrollController.addListener(() {
      // Trigger only when user scrolls to the **top**
      if (_scrollController.position.atEdge &&
          _scrollController.position.pixels == 0 &&
          !isLoading &&
          hasMore) {
        loadMoreMessages();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadInitialMessages();
    });
  }

  Future<void> loadMoreMessages() async {
    if (isLoading || !hasMore) return;

    setState(() => isLoading = true);
    page += 1;

    final newMessagesRaw = await fetchMessages(page, pageSize);

    if (newMessagesRaw.isEmpty) {
      hasMore = false;
      isLoading = false;
      return;
    }

    final scrollBefore = _scrollController.position.pixels;

    // Convert raw messages to internal format
    final newMessages = newMessagesRaw.map((msg) {
      return {
        'message': msg['message'],
        'isMe': msg["message_me"] == 'isMe' ? true : false,
        'isDelivered': msg['isDelivered'],
        'fromUserId': msg['fromUserId'],
        'toUserId': msg['toUserId'],
        'createdAt': msg['createdAt'],
      };
    }).toList();

    // Save scroll height before update
    final scrollExtentBefore = _scrollController.position.maxScrollExtent;

    setState(() {
      _messages.insertAll(0, newMessages);
    });

    // Wait for build, then adjust scroll offset to prevent jump
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scrollExtentAfter = _scrollController.position.maxScrollExtent;
      final delta = scrollExtentAfter - scrollExtentBefore;
      Future.delayed(Duration(milliseconds: 50), () {
        _scrollController.jumpTo(scrollBefore + delta);
      });
    });

    isLoading = false;
  }

  Future<void> loadInitialMessages() async {
    final messages = await fetchMessages(page, pageSize);

    setState(() {
      _messages.clear();
      _messages.addAll(
        messages.reversed.map((msg) {
          return {
            'message': msg['message'],
            'isMe': msg["message_me"] == 'isMe' ? true : false,
            'isDelivered': msg['isDelivered'],
            'fromUserId': msg['fromUserId'],
            'toUserId': msg['toUserId'],
            'createdAt': msg['createdAt'],
          };
        }),
      );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollToBottom();
    });
  }

  void _initSocketListeners() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    SocketService().initSocket(token: token);
    socket = SocketService().socket;

    socket.on('receive-message', (data) {
      if (data['fromUserId'] == widget.userId) {
        setState(() {
          _messages.add({
            'message': data['message'],
            'isMe': false,
            'isDelivered': true,
          });
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          scrollToBottom();
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> fetchMessages(
    int page,
    int pageSize,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await ChatService.getMessages(
        toUserId: widget.userId,
        token: token,
        page: page,
        pageSize: pageSize,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> rawList = data?['data'] ?? [];

        return rawList.map((item) => item as Map<String, dynamic>).toList();
      } else {
        print("Server error: ${response.statusCode}");
      }
    } catch (e, st) {
      print("fetchMessages error: $e\n$st");
    }

    return [];
  }

  Future<void> sendMessage() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final text = _messageController.text.trim();

    final response = await ChatService.addMessage(
      message: text,
      toUserId: widget.userId,
      token: token,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      socket.emit('send-message', {
        'message': text,
        'toUserId': widget.userId,
        'token': token,
      });

      setState(() {
        _messages.add({
          'message': text,
          'isMe': true,
          'isDelivered': widget.isOnline,
          'createdAt': DateTime.now().toString(),
        });
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollToBottom();
      });

      _messageController.clear();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Map<String, List<Map<String, dynamic>>> groupMessagesByDate(
    List<Map<String, dynamic>> messages,
  ) {
    Map<String, List<Map<String, dynamic>>> grouped = {};

    for (var msg in messages) {
      final date = DateFormat(
        'yyyy-MM-dd',
      ).format(DateTime.parse(msg['createdAt']));
      grouped.putIfAbsent(date, () => []).add(msg);
    }

    return grouped;
  }

  String _formatDateHeader(String dateStr) {
    final date = DateTime.parse(dateStr);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDate = DateTime(date.year, date.month, date.day);

    if (msgDate == today) return 'Today';
    if (msgDate == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(date);
  }

  void scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    }
  }

  List<Widget> buildChatItems() {
    final items = <Widget>[];
    final groupedMessages = groupMessagesByDate(_messages);
    final sortedDates = groupedMessages.keys.toList()..sort();

    for (final date in sortedDates) {
      final messages = groupedMessages[date]!;

      // Add date header
      items.add(
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _formatDateHeader(date),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
        ),
      );

      // Add messages under that date
      for (var row in messages) {
        final isMe = row['isMe'];
        final time = DateFormat.jm().format(DateTime.parse(row['createdAt']));

        items.add(
          Align(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 14,
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: isMe ? Colors.blue[100] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(row['message']),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          row['isDelivered'] ? Icons.done_all : Icons.check,
                          size: 14,
                          color: row?['isRead'] != null
                              ? Colors.blue
                              : Colors.grey,
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8, right: 8),
                  child: Text(
                    time,
                    style: const TextStyle(fontSize: 11, color: Colors.black45),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final photoUrl = widget.userPhoto.isNotEmpty
        ? "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${widget.userPhoto}"
        : null;

    final loginUserPhotoUrl;
    if (widget.loggedInUserPhoto.isNotEmpty) {
      final parsed = jsonDecode(widget.loggedInUserPhoto);
      loginUserPhotoUrl =
          "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${parsed["path"]}";
    } else
      loginUserPhotoUrl = null;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.95,
      minChildSize: 0.5,
      maxChildSize: 1.0,
      builder: (_, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // ✅ Drag Handle
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(top: 5, bottom: 2),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: Row(
                  children: [
                    // Back Button
                    IconButton(
                      icon: const Icon(FontAwesomeIcons.angleLeft, size: 16),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),

                    // Profile area with GestureDetector
                    GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          barrierColor: Colors.black.withOpacity(0.2),
                          builder: (context) => UserInfoModal(
                            username: widget.userName,
                            userId: widget.userId,
                            isRequestReceive: false,
                            isRequestSent: true,
                            requestAcceptedRejectedId: '',
                            reqAcceptedRejected: '',
                            isLoading: false,
                            cardKey: GlobalKey(),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          // Profile Photo
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.grey[300],
                            backgroundImage:
                                (photoUrl != null && photoUrl.isNotEmpty)
                                ? NetworkImage(photoUrl)
                                : null,
                            child: (photoUrl == null || photoUrl.isEmpty)
                                ? const Icon(
                                    Icons.person,
                                    size: 18,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),

                          // Username and status
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Username
                              Text(
                                widget.userName.toLowerCase(),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 0),
                              // Online / Offline status
                              Text(
                                widget.isOnline ? "Online" : "Offline",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: widget.isOnline
                                      ? Colors.green
                                      : Colors.grey,
                                  fontWeight: widget.isOnline
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ),

              // ✅ Chat Messages
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  children: buildChatItems(),
                ),
              ),

              // ✅ Message Input Area
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.grey[100],
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: "Type a message...",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.send,
                          color: _canSend ? Colors.blueAccent : Colors.grey,
                        ),
                        onPressed: _canSend
                            ? () {
                                sendMessage();
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
