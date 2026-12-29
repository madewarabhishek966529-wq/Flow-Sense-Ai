import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../repositories/auth_repository.dart';
import 'create_project_dialog.dart';

class ProjectListScreen extends ConsumerStatefulWidget {
  const ProjectListScreen({super.key});

  @override
  ConsumerState<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends ConsumerState<ProjectListScreen> {
  String _searchQuery = '';
  String _selectedPlatform = 'All';

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final projects = firestore.projects.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesPlatform = _selectedPlatform == 'All' || p.platformType == _selectedPlatform;
      return matchesSearch && matchesPlatform;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('FlowSense Projects', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryCyan),
            onPressed: () {
              showDialog(context: context, builder: (ctx) => const CreateProjectDialog());
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Search and Filters
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search projects by name or description...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _selectedPlatform,
                  underline: const SizedBox(),
                  items: ['All', 'Android', 'iOS', 'Web', 'Desktop'].map((plat) {
                    return DropdownMenuItem(value: plat, child: Text(plat));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedPlatform = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Projects Grid
            Expanded(
              child: projects.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                          const SizedBox(height: 12),
                          const Text('No projects matching filters.', style: TextStyle(color: Colors.grey)),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              showDialog(context: context, builder: (ctx) => const CreateProjectDialog());
                            },
                            child: const Text('Create New Project'),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: projects.length,
                      separatorBuilder: (ctx, idx) => const SizedBox(height: 14),
                      itemBuilder: (ctx, idx) {
                        final proj = projects[idx];
                        return GlassCard(
                          onTap: () => context.push('/projects/${proj.id}'),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue.withAlpha(30),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.primaryCyan.withAlpha(50)),
                                  ),
                                  child: Icon(
                                    proj.platformType == 'Android'
                                        ? Icons.android
                                        : proj.platformType == 'iOS'
                                            ? Icons.phone_iphone
                                            : proj.platformType == 'Web'
                                                ? Icons.language
                                                : Icons.desktop_windows,
                                    color: AppColors.primaryCyan,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            proj.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryCyan.withAlpha(30),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              proj.platformType,
                                              style: const TextStyle(fontSize: 10, color: AppColors.primaryCyan, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        proj.description,
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.layers_outlined, size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text('${proj.screenCount} Screens', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          const SizedBox(width: 16),
                                          const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            proj.updatedAt.toString().split(' ')[0],
                                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${proj.overallUxScore.toInt()}%',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: proj.overallUxScore >= 80 ? AppColors.successGreen : AppColors.warningOrange,
                                      ),
                                    ),
                                    const Text('UX SCORE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  onSelected: (val) {
                                    if (val == 'delete') {
                                      firestore.deleteProject(proj.id);
                                    } else if (val == 'builder') {
                                      context.push('/flow-builder/${proj.id}');
                                    }
                                  },
                                  itemBuilder: (ctx) => [
                                    const PopupMenuItem(value: 'builder', child: Text('Open Flow Builder')),
                                    const PopupMenuItem(value: 'delete', child: Text('Delete Project', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(context: context, builder: (ctx) => const CreateProjectDialog());
        },
        backgroundColor: AppColors.primaryCyan,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('New Project', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
