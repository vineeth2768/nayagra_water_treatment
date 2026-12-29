import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/date_formatter.dart';
import '../models/customer_model.dart';
import 'report_table.dart';
import 'service_status_badge.dart';

class CustomerDataTable extends StatelessWidget {
  final List<CustomerModel> customers;
  final void Function(CustomerModel)? onEdit;
  final void Function(CustomerModel)? onDelete;
  final void Function(CustomerModel)? onView;
  final int currentPage;
  final int totalPages;
  final void Function(int)? onPageChanged;

  const CustomerDataTable({
    super.key,
    required this.customers,
    this.onEdit,
    this.onDelete,
    this.onView,
    this.currentPage = 1,
    this.totalPages = 1,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ReportTable<CustomerModel>(
      rows: customers,
      footer: _buildPagination(),
      columns: [
        ReportColumn(
          label: 'Customer Name',
          flex: 13,
          role: ReportColumnRole.title,
          cell: (c) => InkWell(
            onTap: () => onView?.call(c),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
                if (c.totalServicesCompleted > 0)
                  Text(
                    '${c.totalServicesCompleted} services completed',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        ReportColumn(
          label: 'Contact',
          cell: (c) => Text(
            c.phoneNumber,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),
        ReportColumn(
          label: 'Site / City',
          flex: 13,
          cell: (c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.siteName.isNotEmpty ? c.siteName : '-',
                style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
              ),
              if (c.city.isNotEmpty)
                Text(
                  c.city,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        ReportColumn(
          label: 'Plant Type',
          flex: 12,
          cell: (c) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              c.plantType,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        ReportColumn(
          label: 'Installed',
          flex: 9,
          cell: (c) => Text(
            DateFormatter.formatDate(c.installationDate),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
        ReportColumn(
          label: 'Next Service',
          flex: 9,
          cell: (c) {
            final isOverdue = _isOverdue(c);
            final isDueSoon = _isDueSoon(c);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.formatDate(c.nextServiceDate),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isOverdue ? AppColors.danger : AppColors.textPrimary,
                  ),
                ),
                if (c.nextServiceDate != null)
                  Text(
                    DateFormatter.formatRemainingDays(c.nextServiceDate!),
                    style: TextStyle(
                      fontSize: 11,
                      color: isOverdue
                          ? AppColors.danger
                          : (isDueSoon ? AppColors.warning : AppColors.textMuted),
                      fontWeight: isOverdue || isDueSoon ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
              ],
            );
          },
        ),
        ReportColumn(
          label: 'Status',
          width: 140,
          role: ReportColumnRole.badge,
          cell: (c) => ServiceStatusBadge(
            status: _isOverdue(c)
                ? AppConstants.statusOverdue
                : (c.totalServicesCompleted > 0 && c.nextServiceDate == null
                    ? AppConstants.statusCompleted
                    : AppConstants.statusUpcoming),
            isDueSoon: _isDueSoon(c),
          ),
        ),
        ReportColumn(
          label: 'Actions',
          width: 124,
          role: ReportColumnRole.actions,
          cell: (c) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'View Profile & History',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.secondary),
                onPressed: () => onView?.call(c),
              ),
              IconButton(
                tooltip: 'Edit Customer',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                onPressed: () => onEdit?.call(c),
              ),
              IconButton(
                tooltip: 'Delete Customer',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                onPressed: () => onDelete?.call(c),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static bool _isOverdue(CustomerModel c) =>
      c.nextServiceDate != null && DateFormatter.isOverdue(c.nextServiceDate!);

  static bool _isDueSoon(CustomerModel c) =>
      c.nextServiceDate != null && DateFormatter.isDueSoon(c.nextServiceDate!);

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Showing Page $currentPage of $totalPages',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          IconButton(
            tooltip: 'Previous page',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: currentPage > 1 && onPageChanged != null
                ? () => onPageChanged!(currentPage - 1)
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            '$currentPage',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Next page',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: currentPage < totalPages && onPageChanged != null
                ? () => onPageChanged!(currentPage + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
