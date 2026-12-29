import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../repositories/auth_repository.dart';

class CreateProjectDialog extends ConsumerStatefulWidget {
  const CreateProjectDialog({super.key});

  @override
  ConsumerState<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends ConsumerState<CreateProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final String _idempotencyKey = const Uuid().v4();
  String _selectedPlatform = 'Android';
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _submitError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _close() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go('/projects');
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || _submitted) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final firestore = ref.read(firestoreServiceProvider);
      await firestore.createProject(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        platformType: _selectedPlatform,
        idempotencyKey: _idempotencyKey,
      );
      _submitted = true;
      if (mounted) {
        _close();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitError = 'Unable to create project. Please check your details and try again.';
        });
      }
    } finally {
      if (mounted && !_submitted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create New FlowSense Project'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                maxLength: 80,
                validator: Validators.validateProjectName,
                decoration: InputDecoration(
                  labelText: 'Project Name',
                  hintText: 'e.g. ShopEase Mobile App Flow',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                maxLength: 500,
                validator: Validators.validateDescription,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe the user flow journey being analyzed...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Target Platform', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.supportedPlatforms.map((platform) {
                  final isSelected = _selectedPlatform == platform;
                  return ChoiceChip(
                    label: Text(platform),
                    selected: isSelected,
                    selectedColor: AppColors.primaryCyan,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedPlatform = platform);
                    },
                  );
                }).toList(),
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _submitError!,
                  style: const TextStyle(color: AppColors.errorRed, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : _close,
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryCyan,
            foregroundColor: Colors.black,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                )
              : const Text('Create Project', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
