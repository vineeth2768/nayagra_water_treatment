import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import 'app_sidebar.dart';
import 'app_header.dart';

class MainLayout extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 900;
    final currentRoute = GoRouterState.of(context).uri.toString();
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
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
                  title: title,
                  subtitle: subtitle,
                  actions: headerActions,
                  onMenuPressed: isSmallScreen
                      ? () => scaffoldKey.currentState?.openDrawer()
                      : null,
                ),
                Expanded(
                  child: child,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

