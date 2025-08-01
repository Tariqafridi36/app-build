import 'package:flutter/material.dart';

class CustomCollapsibleAppBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double expandedHeight;
  final bool pinned;
  final bool floating;
  final Color? backgroundColor;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  const CustomCollapsibleAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.expandedHeight = 120,
    this.pinned = true,
    this.floating = false,
    this.backgroundColor,
    this.leading,
    this.actions,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: expandedHeight,
      floating: floating,
      pinned: pinned,
      elevation: 0,
      backgroundColor:
          backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      leading: leading,
      actions: actions,
      centerTitle: true,
      title: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
      flexibleSpace: subtitle != null
          ? FlexibleSpaceBar(
              background: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            )
          : null,
      bottom: bottom,
    );
  }
}
