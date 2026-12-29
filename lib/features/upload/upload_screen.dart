import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../models/screen_model.dart';
import '../../repositories/auth_repository.dart';

class UploadScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const UploadScreen({super.key, this.projectId});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  static const _uuid = Uuid();
  final List<PlatformFile> _pickedFiles = [];
  bool _isAnalyzing = false;
  String? _selectedProjectId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedProjectId = widget.projectId;
  }

  String? _resolveTargetProjectId() {
    final firestore = ref.read(firestoreServiceProvider);
    final projects = firestore.projects;
    if (projects.isEmpty) return null;
    if (_selectedProjectId != null && firestore.getProjectById(_selectedProjectId) != null) {
      return _selectedProjectId;
    }
    return projects.first.id;
  }

  Future<void> _pickFiles() async {
    if (_isAnalyzing) return;
    setState(() => _errorMessage = null);

    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
        type: FileType.custom,
        allowedExtensions: Validators.allowedImageExtensions.toList(),
      ).timeout(const Duration(seconds: 60));

      if (result == null || !mounted) return;

      final rejected = <String>[];
      final existingKeys = _pickedFiles.map((f) => '${f.name}:${f.size}').toSet();

      for (final file in result.files) {
        if (_pickedFiles.length >= Validators.maxUploadBatchCount) {
          rejected.add('Maximum ${Validators.maxUploadBatchCount} screenshots per batch.');
          break;
        }
        final validationError = Validators.validateUploadFile(
          name: file.name,
          sizeBytes: file.size,
          bytes: file.bytes,
        );
        if (validationError != null) {
          rejected.add(validationError);
          continue;
        }
        final key = '${file.name}:${file.size}';
        if (!existingKeys.add(key)) {
          continue; // Deduplicate identical re-picks
        }
        _pickedFiles.add(file);
      }

      setState(() {
        if (rejected.isNotEmpty) {
          _errorMessage = rejected.take(2).join('\n');
        }
      });
    } on TimeoutException {
      if (mounted) {
        setState(() => _errorMessage = 'File selection timed out. Please try again.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not access files. Check permissions and try again.');
      }
    }
  }

  Future<void> _processUpload() async {
    if (_isAnalyzing) return;
    final targetProjectId = _resolveTargetProjectId();
    if (targetProjectId == null) {
      setState(() => _errorMessage = 'Create a project first before uploading screenshots.');
      return;
    }
    if (_pickedFiles.isEmpty) {
      setState(() => _errorMessage = 'Select at least one valid PNG, JPG, or WebP screenshot.');
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final firestore = ref.read(firestoreServiceProvider);
      final startIdx = firestore.getScreensForProject(targetProjectId).length;

      final newScreens = <ScreenModel>[];
      for (int i = 0; i < _pickedFiles.length; i++) {
        final f = _pickedFiles[i];
        final cleanTitle = f.name.replaceAll(RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false), '');
        // Heuristic density derived from actual uploaded image payload size (KB)
        final sizeKb = f.size / 1024.0;
        final estimatedComplexity = (25.0 + (sizeKb / 12.0)).clamp(25.0, 90.0).roundToDouble();
        final estimatedElements = (4 + (sizeKb / 40.0).round()).clamp(4, 24);
        newScreens.add(ScreenModel(
          id: 's_up_${_uuid.v4()}',
          projectId: targetProjectId,
          name: cleanTitle.isEmpty ? 'Screen ${startIdx + i + 1}' : cleanTitle,
          category: _guessCategory(f.name),
          imagePath: f.name,
          imageBytes: f.bytes,
          fileSizeBytes: f.size,
          orderIndex: startIdx + i,
          complexityScore: estimatedComplexity,
          detectedElementsCount: estimatedElements,
          dx: 100.0 + ((startIdx + i) * 220.0),
          dy: 100.0,
        ));
      }

      await firestore.addScreensToProject(targetProjectId, newScreens);
      firestore.selectProject(targetProjectId);

      if (mounted) {
        _pickedFiles.clear();
        context.push('/flow-builder/$targetProjectId');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Upload analysis failed. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  String _guessCategory(String filename) {
    final name = filename.toLowerCase();
    if (name.contains('login') || name.contains('auth')) return 'Login Screen';
    if (name.contains('cart')) return 'Cart Page';
    if (name.contains('checkout') || name.contains('pay')) return 'Checkout Flow';
    if (name.contains('product') || name.contains('item')) return 'Product Page';
    if (name.contains('profile') || name.contains('user')) return 'Profile Screen';
    return 'Home Screen / Dashboard';
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final projects = firestore.projects;
    final activeProjectId = _resolveTargetProjectId();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Screenshot Flow Uploader'),
      ),
      body: projects.isEmpty
          ? EmptyStateView(
              icon: Icons.folder_off_outlined,
              title: 'No projects available yet',
              description: 'Create a project first so FlowSense AI knows where to attach your uploaded screens.',
              actionLabel: 'Create New Project',
              actionIcon: Icons.add,
              onAction: () => context.push('/projects/new'),
            )
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(20.0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Select Target Project Dropdown
                        GlassCard(
                          child: Row(
                            children: [
                              const Icon(Icons.folder_outlined, color: AppColors.primaryCyan),
                              const SizedBox(width: 12),
                              const Text('Target Project:', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButton<String>(
                                  value: activeProjectId,
                                  isExpanded: true,
                                  underline: const SizedBox(),
                                  items: projects.map((p) {
                                    return DropdownMenuItem(
                                      value: p.id,
                                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                                    );
                                  }).toList(),
                                  onChanged: _isAnalyzing
                                      ? null
                                      : (val) {
                                          if (val != null) setState(() => _selectedProjectId = val);
                                        },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Drop Zone Card
                        GestureDetector(
                          onTap: _pickFiles,
                          child: GlassCard(
                            padding: const EdgeInsets.all(32),
                            color: AppColors.primaryCyan.withAlpha(12),
                            border: Border.all(color: AppColors.primaryCyan.withAlpha(80), width: 2),
                            child: SizedBox(
                              width: double.infinity,
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryCyan.withAlpha(30),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.cloud_upload_outlined, size: 48, color: AppColors.primaryCyan),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Select App Screenshots',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'PNG, JPG, JPEG, WebP | Max 10 MB each | Up to 20 screens per batch',
                                    style: TextStyle(fontSize: 12, color: Colors.grey),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: _isAnalyzing ? null : _pickFiles,
                                    icon: const Icon(Icons.folder_open),
                                    label: const Text('Browse Files'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryCyan,
                                      foregroundColor: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.errorRed.withAlpha(35),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.errorRed.withAlpha(100)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: AppColors.errorRed, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(_errorMessage!, style: const TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_pickedFiles.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Selected Files (${_pickedFiles.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              TextButton(
                                onPressed: _isAnalyzing ? null : () => setState(() => _pickedFiles.clear()),
                                child: const Text('Clear All'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_pickedFiles.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: _pickedFiles.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final file = _pickedFiles[idx];
                        return GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.image_outlined, color: AppColors.primaryCyan),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      file.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${(file.size / 1024).toStringAsFixed(1)} KB | AI Category: ${_guessCategory(file.name)}',
                                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: _isAnalyzing ? null : () => setState(() => _pickedFiles.removeAt(idx)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                if (_isAnalyzing)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            SkeletonBox(width: 180, height: 16),
                            SizedBox(height: 12),
                            SkeletonBox(height: 52),
                            SizedBox(height: 8),
                            SkeletonBox(height: 52),
                          ],
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverToBoxAdapter(
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isAnalyzing ? null : _processUpload,
                        icon: _isAnalyzing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Flexible(
                          child: Text(
                            _isAnalyzing
                                ? 'Analyzing Screens & Reconstructing Flow...'
                                : 'Launch AI Screen Detection & Flow Builder',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryCyan,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
