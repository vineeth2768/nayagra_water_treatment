import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/validators.dart';
import '../models/technician_model.dart';
import '../providers/technician_provider.dart';
import 'custom_text_field.dart';

class AddEditTechnicianDialog extends StatefulWidget {
  final TechnicianModel? technician;

  const AddEditTechnicianDialog({super.key, this.technician});

  static Future<TechnicianModel?> show(BuildContext context, {TechnicianModel? technician}) {
    return showDialog<TechnicianModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddEditTechnicianDialog(technician: technician),
    );
  }

  @override
  State<AddEditTechnicianDialog> createState() => _AddEditTechnicianDialogState();
}

class _AddEditTechnicianDialogState extends State<AddEditTechnicianDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late String _selectedRole;
  late bool _isActive;
  bool _isSaving = false;

  final List<String> _roleOptions = [
    'Service Technician',
    'Lead RO Engineer',
    'Plant Commissioning Specialist',
    'Maintenance Electrician',
    'Water Quality Specialist',
    'Field Support Technician',
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.technician;
    _nameController = TextEditingController(text: t?.name ?? '');
    _phoneController = TextEditingController(text: t?.phoneNumber ?? '');
    _emailController = TextEditingController(text: t?.email ?? '');
    _selectedRole = t != null && _roleOptions.contains(t.role) ? t.role : _roleOptions[0];
    _isActive = t?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<TechnicianProvider>();

    final isEditing = widget.technician != null;
    final model = TechnicianModel(
      id: widget.technician?.id ?? '',
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      email: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
      role: _selectedRole,
      isActive: _isActive,
      createdAt: widget.technician?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    TechnicianModel? resultModel;
    if (isEditing) {
      final success = await provider.updateTechnician(model);
      if (success) resultModel = model;
    } else {
      resultModel = await provider.addTechnician(model);
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (resultModel != null) {
        Navigator.of(context).pop(resultModel);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Technician updated successfully.' : 'Technician "${resultModel.name}" added successfully.'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Failed to save technician.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.technician != null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            isEditing ? Icons.edit_rounded : Icons.person_add_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(isEditing ? 'Edit Technician' : 'Add New Technician'),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name *',
                  hint: 'e.g., Rajesh Kumar',
                  prefixIcon: const Icon(Icons.person_outline, size: 18),
                  isRequired: true,
                  validator: (val) => Validators.required(val, 'Name is required'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _phoneController,
                  label: 'Phone Number *',
                  hint: 'e.g., +91 9447012345 or +971 50...',
                  prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                  isRequired: true,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedRole,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Designation / Specialization *',
                    prefixIcon: Icon(Icons.badge_outlined, size: 18),
                  ),
                  items: _roleOptions.map((role) {
                    return DropdownMenuItem(value: role, child: Text(role));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _emailController,
                  label: 'Email Address (Optional)',
                  hint: 'e.g., rajesh@nayagra.com',
                  prefixIcon: const Icon(Icons.email_outlined, size: 18),
                ),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active Technician', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Available for field service assignments', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  value: _isActive,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(isEditing ? 'Save Changes' : 'Add Technician'),
        ),
      ],
    );
  }
}
