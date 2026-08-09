import 'dart:developer';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/cubit/pdf_download/pdf_download_cubit.dart';
import 'package:notester/cubit/pdf_download/pdf_download_state.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/domain/repositories/note_repository.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/model/model.dart';
import 'package:notester/presentation/cubits/theme/theme_cubit.dart';
import 'package:notester/presentation/cubits/theme/theme_state.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/ad_service.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/services/fcm_services.dart';
import 'package:notester/utils/dialogs/cannot_share_empty_note_dialog.dart';
import 'package:notester/utils/dialogs/delete_dialog.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/view/notes/notes_list_view.dart';
import 'package:notester/widgets/default_loading_screen.dart';
import 'package:notester/widgets/no_data_widget.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:notester/widgets/sliver_header_text.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final FirebaseCloudStorage _notesService;
  late final FcmServices fcmServices;
  late final AuthServices _auth;
  late final AdService _adService;

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  String? get userId => _auth.currentUser == null ? "" : _auth.currentUser!.id;

  double top = 0.0;

  final _controller = ScrollController();

  double get maxHeight => 200 + MediaQuery.of(context).padding.top;

  double get minHeight => 120;

  late ValueNotifier<String> _filterValue;
  late ValueNotifier<int> _refreshNotifier;
  late ValueNotifier<String?> _selectedFolderId;
  late ValueNotifier<String?> _selectedTag;

  @override
  void initState() {
    _auth = getIt<AuthServices>();
    _notesService = getIt<FirebaseCloudStorage>();
    fcmServices = getIt<FcmServices>();
    _adService = getIt<AdService>();
    debugPrint(userId);
    _filterValue = ValueNotifier<String>("");
    _refreshNotifier = ValueNotifier<int>(0);
    _selectedFolderId = ValueNotifier<String?>(null);
    _selectedTag = ValueNotifier<String?>(null);
    _loadBannerAd();
    super.initState();
  }

  void _loadBannerAd() {
    _bannerAd = _adService.createBannerAd(
      onAdLoaded: () {
        setState(() {
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (error) {
        debugPrint('BannerAd failed to load: $error');
        setState(() {
          _isBannerAdLoaded = false;
        });
      },
    );
  }

  void _snapAppBar() {
    final scrollDistance = maxHeight - minHeight;

    if (_controller.offset > 0 && _controller.offset < scrollDistance) {
      final double snapOffset = _controller.offset / scrollDistance > 0.5 ? scrollDistance : 0;

      Future.microtask(
          () => _controller.animateTo(snapOffset, duration: const Duration(milliseconds: 200), curve: Curves.easeIn));
    }
  }

  @override
  void dispose() {
    _filterValue.dispose();
    _refreshNotifier.dispose();
    _selectedFolderId.dispose();
    _selectedTag.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    // Trigger a rebuild by updating the refresh notifier
    _refreshNotifier.value++;
    // Add a small delay to show the refresh indicator
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PdfDownloadCubit(),
      child: BlocListener<PdfDownloadCubit, PdfDownloadState>(
        listener: (context, state) {
          if (state is PdfDownloadLoading) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Generating PDF...'),
                backgroundColor: Theme.of(context).primaryColor,
              ),
            );
          } else if (state is PdfDownloadSuccess) {
            OpenFile.open(state.filePath);
          } else if (state is PdfDownloadError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: Scaffold(
          drawer: _buildFolderDrawer(context),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(
            children: [
              Expanded(child: _buildNotesTab()),
              if (_isBannerAdLoaded && _bannerAd != null)
                SafeArea(
                  top: false,
                  child: SizedBox(
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotesTab() {
    return ValueListenableBuilder<String>(
      valueListenable: _filterValue,
      builder: (context, filterVal, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: _selectedFolderId,
          builder: (context, folderId, _) {
            return ValueListenableBuilder<String?>(
              valueListenable: _selectedTag,
              builder: (context, selectedTag, _) {
                return ValueListenableBuilder<int>(
                  valueListenable: _refreshNotifier,
                  builder: (context, refreshValue, _) {
                    Stream<Iterable<CloudNote>> stream;
                    if (selectedTag != null && selectedTag.isNotEmpty) {
                      stream = getIt<NoteRepository>().getNotesByTag(ownerUserId: userId!, tag: selectedTag);
                    } else if (folderId != null) {
                      stream = getIt<NoteRepository>().getNotesByFolder(ownerUserId: userId!, folderId: folderId);
                    } else if (filterVal == "fav") {
                      stream = _notesService.allFavouriteNotes(ownerUserId: userId!, favourite: true);
                    } else {
                      stream = _notesService.allNotes(ownerUserId: userId!);
                    }

                    return StreamBuilder<Iterable<CloudNote>>(
                      stream: stream,
                      builder: (context, snapshot) {
                        if (userId == null) {
                          context.go(AppRoutes.login);
                        }

                        switch (snapshot.connectionState) {
                          case ConnectionState.none:
                          case ConnectionState.waiting:
                          case ConnectionState.active:
                          case ConnectionState.done:
                            if (snapshot.hasData) {
                              final allNotes = snapshot.data!;

                              return RefreshIndicator(
                                onRefresh: _onRefresh,
                                child: NotificationListener<ScrollEndNotification>(
                                  onNotification: (_) {
                                    _snapAppBar();
                                    return false;
                                  },
                                  child: CupertinoScrollbar(
                                    controller: _controller,
                                    child: CustomScrollView(
                                      controller: _controller,
                                      physics: const AlwaysScrollableScrollPhysics(),
                                      slivers: [
                                        SliverAppBar(
                                          pinned: true,
                                          stretch: true,
                                          centerTitle: false,
                                          shadowColor: Theme.of(context).colorScheme.shadow,
                                          iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onPrimary),
                                          flexibleSpace: BlocBuilder<ThemeCubit, ThemeState>(
                                            builder: (context, state) => SliverHeaderText(
                                                maxHeight: maxHeight,
                                                minHeight: minHeight,
                                                notesLength: allNotes.isEmpty ? 0 : allNotes.length,
                                                onlyShowFavorite:
                                                    _filterValue.value.toLowerCase() == 'fav' ? true : false,
                                                imagePath: state.isDarkTheme
                                                    ? "assets/notesImage.png"
                                                    : "assets/notesImageLightNew.png"),
                                          ),
                                          expandedHeight: maxHeight - MediaQuery.of(context).padding.top,
                                          leading: StreamBuilder(
                                            stream: _notesService.userData(ownerUserId: userId!),
                                            builder: (context, snapshot) {
                                              switch (snapshot.connectionState) {
                                                case ConnectionState.waiting:
                                                case ConnectionState.active:
                                                  if (snapshot.hasData) {
                                                    final userData = snapshot.data as Iterable<UserModel>;
                                                    return userData.isEmpty
                                                        ? const SizedBox.shrink()
                                                        : Padding(
                                                            padding: const EdgeInsets.all(8),
                                                            child: GestureDetector(
                                                              onTap: () {
                                                                context.push(AppRoutes.settings);
                                                              },
                                                              child: Container(
                                                                decoration: BoxDecoration(
                                                                    border: Border.all(
                                                                        color: Theme.of(context).primaryColor),
                                                                    color:
                                                                        Theme.of(context).colorScheme.primaryContainer,
                                                                    shape: BoxShape.circle),
                                                                child: ClipRRect(
                                                                  borderRadius: BorderRadius.circular(100),
                                                                  child: CachedNetworkImage(
                                                                    memCacheHeight: 200,
                                                                    imageUrl: userData.first.profileImage ?? "",
                                                                    fit: BoxFit.cover,
                                                                    placeholder: (context, url) => Center(
                                                                        child: SimpleCircularLoader(
                                                                            color:
                                                                                Theme.of(context).colorScheme.outline)),
                                                                    errorWidget: (context, url, error) => Icon(
                                                                        Icons.image,
                                                                        color: Theme.of(context).colorScheme.onSurface,
                                                                        size: 26.h),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          );
                                                  } else {
                                                    return const SizedBox(
                                                      height: 70,
                                                      width: 70,
                                                    );
                                                  }

                                                default:
                                                  return const Center(
                                                    child: SimpleCircularLoader(),
                                                  );
                                              }
                                            },
                                          ),
                                          actions: [
                                            IconButton(
                                              onPressed: () {
                                                context.push(AppRoutes.folders);
                                              },
                                              icon: const Icon(Icons.folder_outlined),
                                              tooltip: "Manage Folders",
                                            ),
                                            IconButton(
                                              onPressed: () {
                                                context.push(AppRoutes.createUpdateNote);
                                              },
                                              icon: const Icon(Icons.add),
                                            ),
                                            PopupMenuButton(
                                              color: Theme.of(context).scaffoldBackgroundColor,
                                              elevation: 20,
                                              enabled: true,
                                              icon: const Icon(Icons.filter_list_rounded),
                                              tooltip: "Filter list",
                                              onSelected: (String value) {
                                                _filterValue.value = value;
                                              },
                                              itemBuilder: (context) => [
                                                PopupMenuItem(
                                                  value: "all",
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.list,
                                                        color: Theme.of(context).colorScheme.surface,
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Text("Show All", style: Theme.of(context).textTheme.bodyLarge),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem(
                                                  value: "fav",
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.star,
                                                        color: Theme.of(context).colorScheme.surface,
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Text("Only Favourites",
                                                          style: Theme.of(context).textTheme.bodyLarge),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            )
                                          ],
                                        ),
                                        SliverToBoxAdapter(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: ElevatedButton.icon(
                                                        onPressed: () {
                                                          context.push(AppRoutes.checklists);
                                                        },
                                                        icon: const Icon(Icons.checklist_rounded, size: 20),
                                                        label: const Text('To-Do List'),
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                                          padding:
                                                              const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: ElevatedButton.icon(
                                                        onPressed: () {
                                                          context.push(AppRoutes.scratchpad);
                                                        },
                                                        icon: const Icon(Icons.edit_note_rounded, size: 20),
                                                        label: const Text('Scratch Pad'),
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                                          padding:
                                                              const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // Tag filter chips bar
                                              StreamBuilder<List<LocalTag>>(
                                                stream: getIt<TagRepository>().getTags(ownerUserId: userId ?? ''),
                                                builder: (context, tagSnapshot) {
                                                  final tags = tagSnapshot.data ?? [];
                                                  if (tags.isEmpty) {
                                                    return const SizedBox.shrink();
                                                  }
                                                  return SingleChildScrollView(
                                                    scrollDirection: Axis.horizontal,
                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                    child: Row(
                                                      children: [
                                                        ChoiceChip(
                                                          selected: selectedTag == null,
                                                          showCheckmark: false,
                                                          selectedColor: Theme.of(context).colorScheme.primary,
                                                          backgroundColor: Theme.of(context).primaryColor,
                                                          side: BorderSide(
                                                            color: selectedTag == null
                                                                ? Theme.of(context).colorScheme.primary
                                                                : Theme.of(context).dividerColor.withValues(alpha: 0.3),
                                                          ),
                                                          label: Text(
                                                            'All Tags',
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              fontWeight: selectedTag == null
                                                                  ? FontWeight.bold
                                                                  : FontWeight.normal,
                                                              color: selectedTag == null
                                                                  ? Theme.of(context).colorScheme.onPrimary
                                                                  : Theme.of(context).textTheme.bodyMedium?.color,
                                                            ),
                                                          ),
                                                          onSelected: (_) {
                                                            _selectedTag.value = null;
                                                          },
                                                        ),
                                                        const SizedBox(width: 8),
                                                        ...tags.map((t) {
                                                          final isSelected = selectedTag == t.name;
                                                          return Padding(
                                                            padding: const EdgeInsets.only(right: 8),
                                                            child: ChoiceChip(
                                                              selected: isSelected,
                                                              showCheckmark: false,
                                                              selectedColor: Theme.of(context).colorScheme.primary,
                                                              backgroundColor: Theme.of(context).primaryColor,
                                                              side: BorderSide(
                                                                color: isSelected
                                                                    ? Theme.of(context).colorScheme.primary
                                                                    : Theme.of(context)
                                                                        .dividerColor
                                                                        .withValues(alpha: 0.3),
                                                              ),
                                                              label: Text(
                                                                '#${t.name}',
                                                                style: TextStyle(
                                                                  fontSize: 13,
                                                                  fontWeight:
                                                                      isSelected ? FontWeight.bold : FontWeight.normal,
                                                                  color: isSelected
                                                                      ? Theme.of(context).colorScheme.onPrimary
                                                                      : Theme.of(context).textTheme.bodyMedium?.color,
                                                                ),
                                                              ),
                                                              onSelected: (selected) {
                                                                _selectedTag.value = selected ? t.name : null;
                                                              },
                                                            ),
                                                          );
                                                        }),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (allNotes.isNotEmpty)
                                          NotesListView(
                                            notes: allNotes,
                                            onTap: (note) {
                                              context.push(AppRoutes.createUpdateNote, extra: note);
                                            },
                                            onImageTap: (imageUrl) {
                                              log(imageUrl);
                                              context.push(AppRoutes.notesImage, extra: ImageArgs(imageUrl: imageUrl));
                                            },
                                            onFileTap: (fileArg) {
                                              if (path.extension(fileArg.fileName) == ".pdf") {
                                                context.push(AppRoutes.pdfView, extra: fileArg);
                                              } else {
                                                Utils.launchFile(fileArg.fileUrl);
                                              }
                                            },
                                            onLongPress: (note) {
                                              showBottomSheet(
                                                context: context,
                                                note: note,
                                                onDeleteTap: () async {
                                                  context.pop();

                                                  final shouldDelete = await showDeleteDialog(context);
                                                  log(shouldDelete.toString());
                                                  if (shouldDelete) {
                                                    if (note.imageUrl != "") {
                                                      _notesService.deleteFile(note.imageUrl!);
                                                    }
                                                    if (note.fileUrl != "") {
                                                      _notesService.deleteFile(note.fileUrl!);
                                                    }
                                                    await _notesService.deleteNote(documentId: note.documentId);
                                                  }
                                                },
                                                onShareTap: () async {
                                                  context.pop();
                                                  if (note.text.isEmpty) {
                                                    await showCannotShareEmptyNoteDialog(context);
                                                  } else {
                                                    Share.share(note.text);
                                                  }
                                                },
                                                onDownloadTap: () {
                                                  context.pop();
                                                  _downloadNoteAsPdf(context, note);
                                                },
                                              );
                                            },
                                          )
                                        else
                                          const SliverFillRemaining(
                                            hasScrollBody: false,
                                            child: Center(
                                              child: NoDataWidget(title: "No notes available"),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }
                            return DefaultLoadingScreen(
                              maxHeight: maxHeight,
                              minHeight: minHeight,
                              actions: [
                                IconButton(
                                  onPressed: () {
                                    context.push(AppRoutes.createUpdateNote);
                                  },
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            );
                        }
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _downloadNoteAsPdf(BuildContext context, CloudNote note) {
    final title = note.title.trim();
    final content = note.text.trim();
    final createdDate = note.createdDate == null || note.createdDate!.isEmpty
        ? DateFormat.yMMMMd().format(DateTime.now())
        : DateFormat.yMMMMd().format(DateTime.parse(note.createdDate!));

    if (content.isEmpty && title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cannot download empty note'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    context.read<PdfDownloadCubit>().downloadNoteAsPdf(
          title: title,
          content: content,
          createdDate: createdDate,
        );
  }

  showBottomSheet({
    required BuildContext context,
    required CloudNote note,
    VoidCallback? onDeleteTap,
    VoidCallback? onShareTap,
    VoidCallback? onDownloadTap,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topLeft: Radius.circular(15.0), topRight: Radius.circular(15.0)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 24.h),
          child: Container(
            color: Colors.transparent,
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  onTap: onShareTap,
                  leading: Icon(Icons.share, color: Theme.of(context).colorScheme.onSurface),
                  title: Text("Share", style: Theme.of(context).textTheme.bodyLarge),
                ),
                ListTile(
                  onTap: onDownloadTap,
                  leading: Icon(Icons.download, color: Theme.of(context).colorScheme.onSurface),
                  title: Text("Download as PDF", style: Theme.of(context).textTheme.bodyLarge),
                ),
                ListTile(
                  onTap: onDeleteTap,
                  leading: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                  title: Text("Delete", style: Theme.of(context).textTheme.bodyLarge),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFolderDrawer(BuildContext context) {
    return Drawer(
      child: ValueListenableBuilder<String?>(
        valueListenable: _selectedFolderId,
        builder: (context, selectedFolderId, _) {
          return StreamBuilder<List<LocalFolder>>(
            stream: getIt<FolderRepository>().getFolders(ownerUserId: userId ?? ''),
            builder: (context, snapshot) {
              final folders = snapshot.data ?? [];
              return ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Folders',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Organize your notes',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.8),
                              ),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.folder_copy_outlined),
                    title: const Text('All Notes'),
                    selected: selectedFolderId == null,
                    onTap: () {
                      _selectedFolderId.value = null;
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'MY FOLDERS',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Theme.of(context).hintColor,
                              ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings, size: 18),
                          onPressed: () {
                            Navigator.pop(context);
                            context.push(AppRoutes.folders);
                          },
                        ),
                      ],
                    ),
                  ),
                  if (folders.isEmpty)
                    const ListTile(
                      dense: true,
                      title: Text('No folders created yet', style: TextStyle(color: Colors.grey)),
                    )
                  else
                    ...folders.map((folder) => ListTile(
                          leading: const Icon(Icons.folder, color: Colors.amber),
                          title: Text(folder.name),
                          selected: selectedFolderId == folder.firebaseId,
                          onTap: () {
                            _selectedFolderId.value = folder.firebaseId;
                            _selectedTag.value = null;
                            Navigator.pop(context);
                          },
                        )),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.create_new_folder_outlined),
                    title: const Text('Manage Folders'),
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.folders);
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
