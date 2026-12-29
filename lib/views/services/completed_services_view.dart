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
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class CompletedServicesView extends StatefulWidget {
  const CompletedServicesView({super.key});

  @override
  State<CompletedServicesView> createState() => _CompletedServicesViewState();
}

class _CompletedServicesViewState extends State<CompletedServicesView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<ServiceProvider>().completedSearchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final serviceProvider = context.watch<ServiceProvider>();
    final services = serviceProvider.completedServices;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return MainLayout(
      title: AppStrings.completedServices,
      subtitle: 'Audit log of completed maintenance, technician interventions, and parts replacements',
      headerActions: [
        OutlinedButton.icon(
          onPressed: () => serviceProvider.exportCompletedToCsv(),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 16, vertical: isMobile ? 8 : 12),
          ),
          icon: const Icon(Icons.file_download_outlined, size: 16),
          label: Text(isMobile ? 'CSV' : 'Export CSV', style: TextStyle(fontSize: isMobile ? 12 : 14)),
        ),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Filter Bar
            _buildFilterBar(context, serviceProvider),
            const SizedBox(height: 20),

            if (serviceProvider.isLoading && serviceProvider.allServices.isEmpty)
              const LoadingWidget(message: 'Loading completed service history...')
            else if (services.isEmpty)
              EmptyStateWidget(
                icon: Icons.assignment_turned_in_outlined,
                title: 'No Completed Services Found',
                subtitle: serviceProvider.completedSearchQuery.isNotEmpty ||
                        serviceProvider.completedDateRange != null
                    ? 'Try clearing active search or date filters.'
                    : 'When technicians complete a scheduled 6-month service, it will be permanently cataloged here.',
              )
            else
              _buildCompletedTable(context, services),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, ServiceProvider provider) {
    return Container(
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
          // Search
          LayoutBuilder(
            builder: (context, c) {
              final isSmall = c.maxWidth < 600;
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isSmall ? c.maxWidth : 340,
                  minWidth: isSmall ? c.maxWidth : 220,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: provider.setCompletedSearch,
                  decoration: InputDecoration(
                    hintText: 'Search customer, technician, parts...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                    suffixIcon: provider.completedSearchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              provider.setCompletedSearch('');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              );
            },
          ),

          // Date Range
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range_rounded, size: 16),
                label: Text(
                  provider.completedDateRange != null
                      ? '${DateFormatter.formatShortDate(provider.completedDateRange!.start)} - ${DateFormatter.formatShortDate(provider.completedDateRange!.end)}'
                      : 'Date Completed Range',
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    initialDateRange: provider.completedDateRange,
                  );
                  if (picked != null) {
                    provider.setCompletedDateRange(picked);
                  }
                },
              ),
              if (provider.completedSearchQuery.isNotEmpty || provider.completedDateRange != null)
                TextButton.icon(
                  onPressed: () {
                    _searchController.clear();
                    provider.resetCompletedFilters();
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Reset'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedTable(BuildContext context, List<ServiceModel> services) {
    return ReportTable<ServiceModel>(
      rows: services,
      columns: [
        ReportColumn(
          label: 'Customer',
          flex: 12,
          role: ReportColumnRole.title,
          cell: (s) => InkWell(
            onTap: () => context.go('/customers/${s.customerId}'),
            child: Text(
              s.customerName,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ),
        ),
        ReportColumn(
          label: 'Site',
          flex: 12,
          cell: (s) => Text(s.siteName.isNotEmpty ? s.siteName : '-', style: const TextStyle(fontSize: 13)),
        ),
        ReportColumn(
          label: 'Cycle',
          width: 88,
          role: ReportColumnRole.badge,
          cell: (s) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Service #${s.serviceNumber}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.info),
            ),
          ),
        ),
        ReportColumn(
          label: 'Completed On',
          flex: 9,
          cell: (s) => Text(
            DateFormatter.formatDate(s.completedDate ?? s.updatedAt),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ),
        ReportColumn(
          label: 'Technician',
          flex: 11,
          cell: (s) => Row(
            children: [
              const Icon(Icons.person_pin_circle_outlined, size: 16, color: AppColors.secondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.technicianName ?? 'Unassigned',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
        ReportColumn(
          label: 'Service Work / Notes',
          flex: 20,
          cell: (s) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.serviceNotes ?? 'No notes recorded',
                style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (s.changesMade != null && s.changesMade!.isNotEmpty)
                Text(
                  'Replaced: ${s.changesMade}',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        ReportColumn(
          label: 'Next Scheduled',
          flex: 10,
          cell: (s) => Text(
            DateFormatter.formatDate(s.nextServiceDate),
            style: const TextStyle(fontSize: 12, color: AppColors.secondary, fontWeight: FontWeight.w600),
          ),
        ),
        ReportColumn(
          label: 'Report',
          width: 52,
          role: ReportColumnRole.actions,
          cell: (s) => IconButton(
            tooltip: 'View Full Service Report',
            icon: const Icon(Icons.receipt_long_rounded, size: 18, color: AppColors.primary),
            onPressed: () => _showServiceReportDialog(context, s),
          ),
        ),
      ],
    );
  }

  void _showServiceReportDialog(BuildContext context, ServiceModel service) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: AppColors.info, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Service Report #${service.serviceNumber}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                _reportRow('Customer', service.customerName),
                _reportRow('Plant Site', service.siteName),
                _reportRow('Plant Type', service.plantType),
                _reportRow('Completed Date', DateFormatter.formatDate(service.completedDate ?? service.updatedAt)),
                _reportRow('Lead Technician', service.technicianName ?? '-'),
                _reportRow('Next Scheduled Service', DateFormatter.formatDate(service.nextServiceDate)),
                const SizedBox(height: 12),
                const Text('Work Performed / Service Notes:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    service.serviceNotes ?? 'No notes recorded.',
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
                if (service.changesMade != null && service.changesMade!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Parts Replaced & Consumables:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      service.changesMade!,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _reportRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
