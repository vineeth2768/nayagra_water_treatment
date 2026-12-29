import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import 'app_sidebar.dart';
import 'app_header.dart';

class MainLayout extends StatefulWidget {
  final Widget child;
  final String title;
  final String? subtitle;
  final List<Widget>? headerActions;

  const MainLayout({
    super.key,
    required this.child,
    required this.title,
    this.subtitle,
    this.headerActions,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 900;
    final currentRoute = GoRouterState.of(context).uri.toString();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: isSmallScreen
          ? Drawer(
              width: 270,
              backgroundColor: AppColors.sidebarBg,
              child: SafeArea(
                child: AppSidebar(currentRoute: currentRoute),
              ),
            )
          : null,
      body: Row(
        children: [
          if (!isSmallScreen) AppSidebar(currentRoute: currentRoute),
          Expanded(
            child: Column(
              children: [
                AppHeader(
                  title: widget.title,
                  subtitle: widget.subtitle,
                  actions: widget.headerActions,
                  onMenuPressed: isSmallScreen
                      ? () => _scaffoldKey.currentState?.openDrawer()
                      : null,
                ),
                Expanded(
                  child: SafeArea(top: false, child: widget.child),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

