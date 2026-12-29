import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../repositories/auth_repository.dart';
import 'create_project_dialog.dart';

class ProjectListScreen extends ConsumerStatefulWidget {
  const ProjectListScreen({super.key});

  @override
  ConsumerState<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends ConsumerState<ProjectListScreen> {
  static const int _pageSize = 10;
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  String _selectedPlatform = 'All';
  int _visibleLimit = _pageSize;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = val.trim();
        _visibleLimit = _pageSize;
      });
    });
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _selectedPlatform = 'All';
      _visibleLimit = _pageSize;
    });
  }

  Future<void> _deleteWithUndo(String projectId, String projectName) async {
    final firestore = ref.read(firestoreServiceProvider);
    final snapshot = await firestore.deleteProject(projectId);
    if (!mounted || snapshot == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "$projectName"'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              firestore.restoreProject(snapshot);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final allProjects = firestore.projects;
    final filtered = allProjects.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesPlatform = _selectedPlatform == 'All' || p.platformType == _selectedPlatform;
      return matchesSearch && matchesPlatform;
    }).toList();

    final hasMore = filtered.length > _visibleLimit;
    final visibleProjects = hasMore ? filtered.take(_visibleLimit).toList() : filtered;
    final isFiltering = _searchQuery.isNotEmpty || _selectedPlatform != 'All';

    return Scaffold(
      appBar: AppBar(
        title: const Text('FlowSense Projects', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryCyan),
            tooltip: 'New Project',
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
            // Search and Filters (responsive Wrap on narrow screens)
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 460;
                final searchField = TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search projects...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: _clearFilters,
                          )
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                );
                final platformFilter = DropdownButton<String>(
                  value: _selectedPlatform,
                  underline: const SizedBox(),
                  items: ['All', 'Android', 'iOS', 'Web', 'Desktop'].map((plat) {
                    return DropdownMenuItem(value: plat, child: Text(plat));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedPlatform = val;
                        _visibleLimit = _pageSize;
                      });
                    }
                  },
                );

                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: platformFilter),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    platformFilter,
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Projects List
            Expanded(
              child: visibleProjects.isEmpty
                  ? EmptyStateView(
                      icon: isFiltering ? Icons.filter_list_off : Icons.folder_open,
                      title: isFiltering ? 'No matching projects' : 'No projects yet',
                      description: isFiltering
                          ? 'No projects match your current search or platform filter.'
                          : 'Create your first FlowSense project to upload screenshots and analyze user flows.',
                      actionLabel: isFiltering ? 'Clear Filters' : 'Create New Project',
                      actionIcon: isFiltering ? Icons.clear_all : Icons.add,
                      onAction: isFiltering
                          ? _clearFilters
                          : () {
                              showDialog(context: context, builder: (ctx) => const CreateProjectDialog());
                            },
                    )
                  : ListView.separated(
                      itemCount: visibleProjects.length + (hasMore ? 1 : 0),
                      separatorBuilder: (ctx, idx) => const SizedBox(height: 14),
                      itemBuilder: (ctx, idx) {
                        if (idx == visibleProjects.length) {
                          return Center(
                            child: OutlinedButton.icon(
                              onPressed: () => setState(() => _visibleLimit += _pageSize),
                              icon: const Icon(Icons.expand_more),
                              label: Text('Load More (${filtered.length - visibleProjects.length} remaining)'),
                            ),
                          );
                        }

                        final proj = visibleProjects[idx];
                        return GlassCard(
                          onTap: () {
                            firestore.selectProject(proj.id);
                            context.push('/projects/${proj.id}');
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlue.withAlpha(30),
                                      borderRadius: BorderRadius.circular(12),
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
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          proj.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          proj.description.isEmpty ? 'No description provided.' : proj.description,
                                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${proj.overallUxScore.toInt()}%',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: proj.overallUxScore >= 80
                                              ? AppColors.successGreen
                                              : AppColors.warningOrange,
                                        ),
                                      ),
                                      const Text(
                                        'UX',
                                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == 'delete') {
                                        _deleteWithUndo(proj.id, proj.name);
                                      } else if (val == 'builder') {
                                        firestore.selectProject(proj.id);
                                        context.push('/flow-builder/${proj.id}');
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(value: 'builder', child: Text('Open Flow Builder')),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete Project', style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryCyan.withAlpha(30),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      proj.platformType,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.primaryCyan,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.layers_outlined, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '${proj.screenCount} Screens',
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          proj.updatedAt.toString().split(' ')[0],
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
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
