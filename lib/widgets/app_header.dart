import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_formatter.dart';
import '../routes/route_names.dart';

class AppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final VoidCallback? onMenuPressed;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.onMenuPressed,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 900;
    final bool isMobile = screenWidth < 600;
    final List<Widget> nonSpacerActions =
        actions?.where((w) => w is! SizedBox).toList() ?? [];
    final bool stackActionsOnMobile = isMobile && nonSpacerActions.length > 2;

    final Widget actionRow = actions != null
        ? Wrap(
            spacing: isMobile ? 6 : 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.end,
            children: stackActionsOnMobile ? nonSpacerActions : actions!,
          )
        : ElevatedButton.icon(
            onPressed: () => context.go(RouteNames.addCustomer),
            icon: const Icon(Icons.person_add_rounded, size: 16),
            label: Text(isMobile ? 'Add' : 'Add Customer'),
            style: isMobile
                ? ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    textStyle: const TextStyle(fontSize: 12),
                  )
                : null,
          );

    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 8 : 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isSmallScreen) ...[
                IconButton(
                  tooltip: 'Open Menu',
                  icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary),
                  onPressed: onMenuPressed ?? () => Scaffold.maybeOf(context)?.openDrawer(),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && !isMobile) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (!isSmallScreen) ...[
                // Today's date indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        DateFormatter.formatDate(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
              ],
              if (!stackActionsOnMobile) ...[
                const SizedBox(width: 8),
                if (isMobile)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: screenWidth * 0.55),
                    child: actionRow,
                  )
                else
                  actionRow,
              ],
            ],
          ),
          if (stackActionsOnMobile) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: actionRow,
            ),
          ],
        ],
      ),
    );
  }
}

