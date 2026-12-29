import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/service_model.dart';
import '../../providers/service_provider.dart';
import '../../widgets/main_layout.dart';
import '../../widgets/report_table.dart';
import '../../widgets/service_status_badge.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class ServiceHistoryView extends StatefulWidget {
  const ServiceHistoryView({super.key});

  @override
  State<ServiceHistoryView> createState() => _ServiceHistoryViewState();
}

class _ServiceHistoryViewState extends State<ServiceHistoryView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatus = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final serviceProvider = context.watch<ServiceProvider>();
    final allServices = serviceProvider.allServices;

    // Filter
    var filtered = allServices.where((s) {
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final match = s.customerName.toLowerCase().contains(q) ||
            s.siteName.toLowerCase().contains(q) ||
            s.city.toLowerCase().contains(q) ||
            (s.technicianName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'Completed' && !s.isCompleted) return false;
        if (_selectedStatus == 'Overdue' && !s.isOverdue) return false;
        if (_selectedStatus == 'Upcoming' && (s.isCompleted || s.isOverdue)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return MainLayout(
      title: AppStrings.serviceHistory,
      subtitle: 'Complete chronological maintenance ledger for all registered water treatment facilities',
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Filter controls
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  LayoutBuilder(
                    builder: (context, c) {
                      final isSmall = c.maxWidth < 600;
                      return ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isSmall ? c.maxWidth : 320,
                          minWidth: isSmall ? c.maxWidth : 220,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Search ledger by customer, site, technician...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 16),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                      );
                    },
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Upcoming', 'Overdue', 'Completed'].map((status) {
                      final isSelected = _selectedStatus == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        selectedColor: AppColors.secondary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          if (selected) setState(() => _selectedStatus = status);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (serviceProvider.isLoading && allServices.isEmpty)
              const LoadingWidget(message: 'Loading service ledger...')
            else if (filtered.isEmpty)
              const EmptyStateWidget(
                icon: Icons.history_rounded,
                title: 'No Service Ledger Entries',
                subtitle: 'No records match the current filter selection.',
              )
            else
              ReportTable<ServiceModel>(
                rows: filtered,
                columns: [
                  ReportColumn(
                    label: 'Date',
                    flex: 9,
                    cell: (s) => Text(
                      DateFormatter.formatDate(s.isCompleted ? (s.completedDate ?? s.serviceDate) : s.serviceDate),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  ReportColumn(
                    label: 'Customer',
                    flex: 13,
                    role: ReportColumnRole.title,
                    cell: (s) => InkWell(
                      onTap: () => context.go('/customers/${s.customerId}'),
                      child: Text(
                        s.customerName,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary, fontSize: 13),
                      ),
                    ),
                  ),
                  ReportColumn(
                    label: 'Site',
                    flex: 13,
                    cell: (s) => Text(s.siteName.isNotEmpty ? s.siteName : '-', style: const TextStyle(fontSize: 12)),
                  ),
                  ReportColumn(
                    label: 'Service #',
                    width: 76,
                    cell: (s) => Text(
                      'Service #${s.serviceNumber}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                  ReportColumn(
                    label: 'Plant Type',
                    flex: 13,
                    cell: (s) => Text(s.plantType, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ),
                  ReportColumn(
                    label: 'Status',
                    width: 140,
                    role: ReportColumnRole.badge,
                    cell: (s) => ServiceStatusBadge(
                      status: s.dynamicStatus,
                      isDueSoon: s.isDueSoon,
                    ),
                  ),
                  ReportColumn(
                    label: 'Technician',
                    flex: 11,
                    cell: (s) => Text(s.technicianName ?? '-', style: const TextStyle(fontSize: 12)),
                  ),
                  ReportColumn(
                    label: 'Profile',
                    width: 56,
                    role: ReportColumnRole.actions,
                    cell: (s) => IconButton(
                      tooltip: 'View Customer Profile',
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.secondary),
                      onPressed: () => context.go('/customers/${s.customerId}'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
