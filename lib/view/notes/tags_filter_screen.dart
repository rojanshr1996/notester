import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/utils/constants.dart';

class TagsFilterScreen extends StatefulWidget {
  final String? initialSelectedTag;

  const TagsFilterScreen({super.key, this.initialSelectedTag});

  @override
  State<TagsFilterScreen> createState() => _TagsFilterScreenState();
}

class _TagsFilterScreenState extends State<TagsFilterScreen> {
  late final AuthServices _auth;
  late final TextEditingController _searchController;
  String _searchQuery = '';
  String? _selectedTag;

  String get _userId => _auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _auth = getIt<AuthServices>();
    _searchController = TextEditingController();
    _selectedTag = widget.initialSelectedTag;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Filter by Tag',
          softWrap: true,
          maxLines: null,
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: bold,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        centerTitle: false,
      ),
      body: Column(
        children: [
          if (_selectedTag != null && _selectedTag!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Active filter: #$_selectedTag',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: semibold,
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                          color:
                              theme.colorScheme.error.withValues(alpha: 0.5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _selectedTag = null;
                      });
                      context.pop('');
                    },
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('Clear Filter'),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Search tags...',
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: theme.colorScheme.onSurface,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: theme.colorScheme.onSurface,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                filled: true,
                fillColor: theme.primaryColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<LocalTag>>(
              stream: getIt<TagRepository>().getTags(ownerUserId: _userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: theme.colorScheme.onSurface,
                    ),
                  );
                }

                final allTags = snapshot.data ?? [];
                final filteredTags = allTags.where((t) {
                  return t.name.toLowerCase().contains(_searchQuery);
                }).toList();

                final isAllNotesSelected =
                    _selectedTag == null || _selectedTag!.isEmpty;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isAllNotesSelected
                              ? (isDark
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.primary)
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.15),
                        ),
                      ),
                      tileColor: isAllNotesSelected
                          ? (isDark
                              ? theme.colorScheme.onSurface
                                  .withValues(alpha: 0.2)
                              : theme.colorScheme.primary
                                  .withValues(alpha: 0.15))
                          : theme.primaryColor,
                      leading: Icon(
                        Icons.label_off_outlined,
                        color: theme.colorScheme.onSurface,
                      ),
                      title: Text(
                        'All Notes (No Tag Filter)',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: semibold,
                        ),
                      ),
                      trailing: isAllNotesSelected
                          ? Icon(
                              Icons.check_circle,
                              color: isDark
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        context.pop('');
                      },
                    ),
                    const SizedBox(height: 12),
                    if (filteredTags.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            _searchQuery.isEmpty
                                ? 'No tags created yet.'
                                : 'No tags match "$_searchQuery".',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.hintColor,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      )
                    else
                      ...filteredTags.map((tag) {
                        final isSelected = _selectedTag == tag.name;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isSelected
                                    ? (isDark
                                        ? theme.colorScheme.onSurface
                                        : theme.colorScheme.primary)
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.15),
                              ),
                            ),
                            tileColor: isSelected
                                ? (isDark
                                    ? theme.colorScheme.onSurface
                                        .withValues(alpha: 0.2)
                                    : theme.colorScheme.primary
                                        .withValues(alpha: 0.15))
                                : theme.primaryColor,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.tag,
                                size: 20.w,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            title: Text(
                              '#${tag.name}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: isSelected ? bold : semibold,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle,
                                    color: isDark
                                        ? theme.colorScheme.onSurface
                                        : theme.colorScheme.primary,
                                  ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: theme.colorScheme.error,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor:
                                            theme.colorScheme.surface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(24.r),
                                          side: BorderSide(
                                            color: theme.colorScheme.outline
                                                .withValues(alpha: 0.15),
                                          ),
                                        ),
                                        title: Text(
                                          'Delete Tag',
                                          softWrap: true,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        content: Text(
                                          'Are you sure you want to delete tag "#${tag.name}"?',
                                          softWrap: true,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.75),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: Text(
                                              'Cancel',
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: theme
                                                    .colorScheme.onSurface
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  theme.colorScheme.error,
                                              foregroundColor:
                                                  theme.colorScheme.onError,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12.r),
                                              ),
                                            ),
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: Text(
                                              'Delete',
                                              style: TextStyle(
                                                fontSize: 14.sp,
                                                fontWeight: FontWeight.bold,
                                                color:
                                                    theme.colorScheme.onError,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await getIt<TagRepository>().deleteTag(
                                          firebaseId: tag.firebaseId);
                                      if (_selectedTag == tag.name) {
                                        setState(() {
                                          _selectedTag = null;
                                        });
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              context.pop(tag.name);
                            },
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
