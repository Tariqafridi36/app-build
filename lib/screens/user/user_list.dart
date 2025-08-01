import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile/widgets/app_bar.dart';
import 'package:mobile/widgets/shimmer_loader.dart';
import 'package:mobile/widgets/user_card.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<dynamic> users = [];
  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMoreData = true;

  int currentPage = 1;
  final int limit = 8;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    fetchUsers();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoadingMore &&
          hasMoreData) {
        fetchMoreUsers();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// ✅ Fetch users (can also refresh)
  Future<void> fetchUsers({bool isRefresh = false}) async {
    if (isRefresh) {
      currentPage = 1;
      users.clear();
      hasMoreData = true;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    // Only show full-screen loader if not refreshing
    if (!isRefresh) setState(() => isLoading = true);
    await Future.delayed(const Duration(seconds: 1));

    final response = await UserService.getUsers(token, currentPage, limit, "");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final records = data['data']['records'];

      setState(() {
        if (isRefresh) {
          users = records; // fresh data
        } else {
          users.addAll(records);
        }
        hasMoreData = records.length == limit;
      });
    }

    if (!mounted) return;
    setState(() => isLoading = false);
  }

  /// ✅ Fetch more for pagination
  Future<void> fetchMoreUsers() async {
    if (!hasMoreData) return;
    setState(() => isLoadingMore = true);
    currentPage++;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final response = await UserService.getUsers(token, currentPage, limit, "");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newRecords = data?['data']?['records'] ?? {};

      setState(() {
        if (newRecords.length > 0) {
          users.addAll(newRecords);
          hasMoreData = newRecords.length == limit;
        }
      });
    }

    setState(() => isLoadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: isLoading
          ? ShimmerLoader()
          : NestedScrollView(
              controller: _scrollController,
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                const CustomCollapsibleAppBar(
                  title: "Explore",
                  subtitle: "Find & Explore People",
                  expandedHeight: 120,
                ),
              ],
              body: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () async {
                        await fetchUsers(isRefresh: true);
                      },
                      child: MasonryGridView.count(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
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
                    ),
            ),
    );
  }
}
