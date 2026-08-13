import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:notester/widgets/staggered_entrance.dart';

class TagSelectionScreen extends StatefulWidget {
  final List<String> initialSelectedTags;

  const TagSelectionScreen({
    super.key,
    this.initialSelectedTags = const [],
  });

  @override
  State<TagSelectionScreen> createState() => _TagSelectionScreenState();
}

class _TagSelectionScreenState extends State<TagSelectionScreen> {
  late List<String> _selectedTags;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _newTagController = TextEditingController();
  String _searchQuery = '';
  String get _userId => getIt<AuthServices>().currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _selectedTags = List<String>.from(widget.initialSelectedTags);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newTagController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredItem({
    Key? key,
    required int index,
    required Widget child,
  }) {
    return StaggeredEntrance(
      key: key,
      index: index,
      child: child,
    );
  }

  void _toggleTag(String tagName) {
    setState(() {
      if (_selectedTags.contains(tagName)) {
        _selectedTags.remove(tagName);
      } else {
        if (_selectedTags.length >= 4) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('You can add at most 4 tags per note.'),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        _selectedTags.add(tagName);
      }
    });
  }

  Future<void> _addNewTag(List<LocalTag> existingTags) async {
    final tagName = _newTagController.text.trim();
    if (tagName.isEmpty) return;

    final matchingTag = existingTags
        .where((t) => t.name.trim().toLowerCase() == tagName.toLowerCase())
        .firstOrNull;

    if (matchingTag != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tag "#${matchingTag.name}" already exists.'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );

      if (!_selectedTags.contains(matchingTag.name)) {
        if (_selectedTags.length >= 4) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('You can add at most 4 tags per note.'),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 2),
            ),
          );
          _newTagController.clear();
          return;
        }
        setState(() {
          _selectedTags.add(matchingTag.name);
          _newTagController.clear();
        });
      } else {
        _newTagController.clear();
      }
      return;
    }

    if (_selectedTags.length >= 4 && !_selectedTags.contains(tagName)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You can add at most 4 tags per note.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    await getIt<TagRepository>().createTag(ownerUserId: _userId, name: tagName);

    setState(() {
      if (!_selectedTags.contains(tagName)) {
        _selectedTags.add(tagName);
      }
      _newTagController.clear();
    });
  }

  Future<void> _deleteTagFromSystem(LocalTag tag) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
            side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
          ),
          title: Text(
            'Delete Tag',
            softWrap: true,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          content: Text(
            'Are you sure you want to delete tag "#${tag.name}" permanently from the system?',
            softWrap: true,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'Delete',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onError,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await getIt<TagRepository>().deleteTag(firebaseId: tag.firebaseId);
      setState(() {
        _selectedTags.remove(tag.name);
      });
    }
  }

  Widget _buildHeaderCard(BuildContext context) {
    final theme = Theme.of(context);
    final isMaxReached = _selectedTags.length >= 4;

    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 10.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color:
                      (isMaxReached ? Colors.orange : theme.colorScheme.primary)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.tag_rounded,
                  color:
                      isMaxReached ? Colors.orange : theme.colorScheme.primary,
                  size: 20.r,
                ),
              ),
              SizedBox(width: 10.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedTags.length} / 4 Tags Selected',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isMaxReached
                          ? Colors.orange
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    isMaxReached
                        ? 'Maximum tag limit reached'
                        : 'Select tags for your note',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            ),
            onPressed: () => context.pop(_selectedTags),
            icon: Icon(Icons.check_rounded, size: 18.r),
            label: Text(
              'Done',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndAddSection(
      BuildContext context, List<LocalTag> allTags) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.all(16.r),
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: CustomTextEnterField(
                  textEditingController: _newTagController,
                  hintText: 'Type new tag name...',
                  fillColor: isDark
                      ? theme.scaffoldBackgroundColor
                      : theme.colorScheme.surface,
                  filled: true,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                  hintStyle: TextStyle(
                    fontSize: 13.sp,
                    color: theme.hintColor.withValues(alpha: 0.6),
                  ),
                  prefixIcon: Icon(
                    Icons.local_offer_outlined,
                    color: theme.colorScheme.primary,
                    size: 18.r,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                  onFormSubmitted: (_) => _addNewTag(allTags),
                ),
              ),
              SizedBox(width: 8.w),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: () => _addNewTag(allTags),
                child: Text(
                  'Add',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          CustomTextEnterField(
            textEditingController: _searchController,
            hintText: 'Search existing tags...',
            fillColor: isDark
                ? theme.scaffoldBackgroundColor
                : theme.colorScheme.surface,
            filled: true,
            style: TextStyle(
              fontSize: 14.sp,
              color: theme.colorScheme.onSurface,
            ),
            hintStyle: TextStyle(
              fontSize: 13.sp,
              color: theme.hintColor.withValues(alpha: 0.6),
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val.trim().toLowerCase();
              });
            },
            prefixIcon: Icon(
              Icons.search_rounded,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              size: 20.r,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear_rounded,
                        color: theme.hintColor, size: 18.r),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RemoveFocus(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          context.pop(_selectedTags);
        },
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: theme.colorScheme.onSurface,
                size: 20.r,
              ),
              onPressed: () => context.pop(_selectedTags),
            ),
            title: Text(
              'Select Note Tags',
              softWrap: true,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
          ),
          body: StreamBuilder<List<LocalTag>>(
            stream: getIt<TagRepository>().getTags(ownerUserId: _userId),
            builder: (context, snapshot) {
              final allTags = snapshot.data ?? [];

              return SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildStaggeredItem(
                        key: const ValueKey('header_card'),
                        index: 0,
                        child: _buildHeaderCard(context),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _buildStaggeredItem(
                        key: const ValueKey('search_add_card'),
                        index: 1,
                        child: _buildSearchAndAddSection(context, allTags),
                      ),
                    ),

                    // Selected Tags Chips Bar
                    if (_selectedTags.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: _buildStaggeredItem(
                          key: const ValueKey('active_tags_header'),
                          index: 2,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 6.h),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16.r,
                                  color: theme.colorScheme.primary,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  'Active Note Tags:',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedTags.clear();
                                    });
                                  },
                                  child: Text(
                                    'Clear All',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.error,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _buildStaggeredItem(
                          key: const ValueKey('active_tags_wrap'),
                          index: 3,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.w, vertical: 4.h),
                            child: Wrap(
                              spacing: 8.w,
                              runSpacing: 8.h,
                              children: _selectedTags.map((tag) {
                                return Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 6.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.circular(20.r),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.25),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '#$tag',
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onPrimary,
                                        ),
                                      ),
                                      SizedBox(width: 4.w),
                                      GestureDetector(
                                        onTap: () => _toggleTag(tag),
                                        child: Icon(
                                          Icons.cancel_rounded,
                                          size: 16.r,
                                          color: theme.colorScheme.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ],

                    SliverToBoxAdapter(
                      child: _buildStaggeredItem(
                        key: const ValueKey('all_tags_header'),
                        index: 4,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
                          child: Text(
                            'All Available Tags',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Tags List Section
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const SliverFillRemaining(
                        child: Center(child: SimpleCircularLoader()),
                      )
                    else ...[
                      () {
                        final filteredTags = _searchQuery.isEmpty
                            ? allTags
                            : allTags
                                .where((t) =>
                                    t.name.toLowerCase().contains(_searchQuery))
                                .toList();

                        if (filteredTags.isEmpty) {
                          return SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildStaggeredItem(
                              key: const ValueKey('empty_tags_card'),
                              index: 5,
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24.r),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(18.r),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.local_offer_outlined,
                                          size: 48.r,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                      SizedBox(height: 14.h),
                                      Text(
                                        _searchQuery.isEmpty
                                            ? 'No tags created yet.'
                                            : 'No tags matching "$_searchQuery".',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.65),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }

                        return SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 4.h,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final tagObj = filteredTags[index];
                                final isSelected =
                                    _selectedTags.contains(tagObj.name);

                                return _buildStaggeredItem(
                                  key:
                                      ValueKey('tag_item_${tagObj.firebaseId}'),
                                  index: index + 5,
                                  child: Padding(
                                    padding: EdgeInsets.only(bottom: 8.h),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.surface,
                                        borderRadius:
                                            BorderRadius.circular(16.r),
                                        border: Border.all(
                                          color: isSelected
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme.outline
                                                  .withValues(alpha: 0.15),
                                          width: isSelected ? 2.0 : 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: theme.colorScheme.shadow,
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius:
                                            BorderRadius.circular(16.r),
                                        clipBehavior: Clip.antiAlias,
                                        child: ListTile(
                                          onTap: () => _toggleTag(tagObj.name),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 14.w,
                                            vertical: 2.h,
                                          ),
                                          leading: Container(
                                            padding: EdgeInsets.all(8.r),
                                            decoration: BoxDecoration(
                                              color: (isSelected
                                                      ? theme
                                                          .colorScheme.primary
                                                      : theme.colorScheme
                                                          .onSurface)
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                            ),
                                            child: Icon(
                                              Icons.local_offer_rounded,
                                              color: isSelected
                                                  ? theme.colorScheme.primary
                                                  : theme.colorScheme.onSurface
                                                      .withValues(alpha: 0.7),
                                              size: 18.r,
                                            ),
                                          ),
                                          title: Text(
                                            '#${tagObj.name}',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color:
                                                  theme.colorScheme.onSurface,
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Checkbox(
                                                value: isSelected,
                                                activeColor:
                                                    theme.colorScheme.primary,
                                                checkColor:
                                                    theme.colorScheme.onPrimary,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          4.r),
                                                ),
                                                onChanged: (_) =>
                                                    _toggleTag(tagObj.name),
                                              ),
                                              IconButton(
                                                icon: Icon(
                                                  Icons.delete_outline_rounded,
                                                  color:
                                                      theme.colorScheme.error,
                                                  size: 20.r,
                                                ),
                                                tooltip: 'Delete Tag',
                                                onPressed: () =>
                                                    _deleteTagFromSystem(
                                                        tagObj),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: filteredTags.length,
                            ),
                          ),
                        );
                      }(),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
