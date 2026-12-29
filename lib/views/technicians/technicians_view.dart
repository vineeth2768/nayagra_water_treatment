import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/technician_model.dart';
import '../../providers/technician_provider.dart';
import '../../widgets/main_layout.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/add_edit_technician_dialog.dart';

class TechniciansView extends StatefulWidget {
  const TechniciansView({super.key});

  @override
  State<TechniciansView> createState() => _TechniciansViewState();
}

class _TechniciansViewState extends State<TechniciansView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TechnicianProvider>().refreshTechnicians();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddEditDialog({TechnicianModel? technician}) {
    AddEditTechnicianDialog.show(context, technician: technician);
  }

  Future<void> _handleDelete(TechnicianModel technician) async {
    final confirm = await ConfirmationDialog.show(
      context,
      title: 'Delete Technician',
      message: 'Are you sure you want to remove "${technician.name}" from the technician roster?',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      final success = await context.read<TechnicianProvider>().deleteTechnician(technician.id);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Technician removed successfully.'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TechnicianProvider>();
    final technicians = provider.filteredTechnicians;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return MainLayout(
      title: 'Technicians',
      subtitle: 'Manage field engineers, RO plant technicians, and service team members (${provider.allTechnicians.length} total)',
      headerActions: [
        ElevatedButton.icon(
          onPressed: () => _showAddEditDialog(),
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 16, vertical: isMobile ? 8 : 12),
          ),
          icon: const Icon(Icons.person_add_rounded, size: 16),
          label: Text(isMobile ? 'Add' : 'Add Technician', style: TextStyle(fontSize: isMobile ? 12 : 14)),
        ),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search & Filter Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by technician name, phone, or specialization...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  provider.setSearchQuery('');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      onChanged: (val) => provider.setSearchQuery(val),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Content
            if (provider.isLoading && provider.allTechnicians.isEmpty)
              const LoadingWidget(message: 'Loading technician roster...')
            else if (technicians.isEmpty)
              EmptyStateWidget(
                title: provider.searchQuery.isNotEmpty ? 'No Technicians Found' : 'No Technicians Registered',
                subtitle: provider.searchQuery.isNotEmpty
                    ? 'No technician matches "${provider.searchQuery}". Try a different keyword.'
                    : 'Click "Add Technician" to register your field service engineers and assign them to plant maintenance jobs.',
                actionLabel: provider.searchQuery.isNotEmpty ? null : 'Add Technician',
                onAction: provider.searchQuery.isNotEmpty ? null : () => _showAddEditDialog(),
              )
            else
              _buildTechniciansGrid(context, technicians),
          ],
        ),
      ),
    );
  }

  Widget _buildTechniciansGrid(BuildContext context, List<TechnicianModel> list) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 100 + MediaQuery.textScalerOf(context).scale(80),
          ),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final t = list[index];
            return _buildTechnicianCard(context, t);
          },
        );
      },
    );
  }

  Widget _buildTechnicianCard(BuildContext context, TechnicianModel t) {
    final initials = t.name.trim().isNotEmpty
        ? t.name.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
        : 'TC';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Avatar, Name, Status, Actions
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.role,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'Edit Technician',
                onPressed: () => _showAddEditDialog(technician: t),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                tooltip: 'Delete Technician',
                onPressed: () => _handleDelete(t),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),

          // Contact Details
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 15, color: AppColors.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: SelectableText(
                  t.phoneNumber,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: t.isActive ? AppColors.successLight : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: t.isActive
                        ? AppColors.success.withValues(alpha: 0.3)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.isActive ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      t.isActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: t.isActive ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (t.email != null && t.email!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.email_outlined, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.email!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
