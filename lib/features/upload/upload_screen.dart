import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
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
  final List<PlatformFile> _pickedFiles = [];
  bool _isAnalyzing = false;
  String _selectedProjectId = 'proj_1';

  @override
  void initState() {
    super.initState();
    if (widget.projectId != null) {
      _selectedProjectId = widget.projectId!;
    }
  }

  void _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.image,
    );

    if (result != null) {
      setState(() {
        _pickedFiles.addAll(result.files);
      });
    }
  }

  void _processUpload() async {
    if (_pickedFiles.isEmpty && _selectedProjectId.isEmpty) return;

    setState(() => _isAnalyzing = true);
    await Future.delayed(const Duration(milliseconds: 1400)); // AI Processing Simulation

    final firestore = ref.read(firestoreServiceProvider);
    
    // Generate new AI Detected Screen Models from uploaded files or demo uploads
    List<ScreenModel> newScreens = [];
    int startIdx = firestore.getScreensForProject(_selectedProjectId).length;

    if (_pickedFiles.isNotEmpty) {
      for (int i = 0; i < _pickedFiles.length; i++) {
        final f = _pickedFiles[i];
        newScreens.add(ScreenModel(
          id: 's_up_${DateTime.now().millisecondsSinceEpoch}_$i',
          projectId: _selectedProjectId,
          name: f.name.replaceAll('.png', '').replaceAll('.jpg', ''),
          category: _guessCategory(f.name),
          imagePath: f.path ?? f.name,
          orderIndex: startIdx + i,
          complexityScore: 40.0 + (i * 12.0) % 50.0,
          detectedElementsCount: 6 + i * 2,
          dx: 100.0 + (i * 220.0),
          dy: 100.0,
        ));
      }
    } else {
      // Default demo uploads
      newScreens.add(ScreenModel(
        id: 's_up_${DateTime.now().millisecondsSinceEpoch}',
        projectId: _selectedProjectId,
        name: 'New Uploaded Screen',
        category: 'Product Page',
        imagePath: 'assets/mock/uploaded.png',
        orderIndex: startIdx,
        complexityScore: 55.0,
        dx: 100.0 + (startIdx * 220.0),
        dy: 100.0,
      ));
    }

    await firestore.addScreensToProject(_selectedProjectId, newScreens);

    if (mounted) {
      setState(() => _isAnalyzing = false);
      context.push('/flow-builder/$_selectedProjectId');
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Screenshot Flow Uploader'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Select Target Project Dropdown
            GlassCard(
              child: Row(
                children: [
                  const Icon(Icons.folder_outlined, color: AppColors.primaryCyan),
                  const SizedBox(width: 12),
                  const Text('Target Project: ', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButton<String>(
                      value: projects.any((p) => p.id == _selectedProjectId)
                          ? _selectedProjectId
                          : (projects.isNotEmpty ? projects.first.id : null),
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: projects.map((p) {
                        return DropdownMenuItem(value: p.id, child: Text(p.name));
                      }).toList(),
                      onChanged: (val) {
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
                padding: const EdgeInsets.all(40),
                color: AppColors.primaryCyan.withAlpha(12),
                border: Border.all(color: AppColors.primaryCyan.withAlpha(80), width: 2),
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
                      'Drag & Drop Screenshots Here',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Supports PNG, JPG, JPEG, WebP | Batch upload entire application flows',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _pickFiles,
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
            const SizedBox(height: 24),

            // Uploaded Files List
            if (_pickedFiles.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Selected Files (${_pickedFiles.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton(
                    onPressed: () => setState(() => _pickedFiles.clear()),
                    child: const Text('Clear All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pickedFiles.length,
                separatorBuilder: (ctx, idx) => const SizedBox(height: 8),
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
                              Text(file.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text('${(file.size / 1024).toStringAsFixed(1)} KB | AI Category: ${_guessCategory(file.name)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _pickedFiles.removeAt(idx)),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],

            // Launch AI Screen Detection & Flow Reconstruction Action
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isAnalyzing ? null : _processUpload,
                icon: _isAnalyzing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  _isAnalyzing ? 'AI Detecting Screens & Reconstructing Flow...' : 'Launch AI Screen Detection & Flow Builder',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryCyan,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
