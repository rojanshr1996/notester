import 'dart:developer';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/view/profile/edit_profile_dialog.dart';
import 'package:notester/widgets/staggered_entrance.dart';
import 'package:path/path.dart' as p;

class ProfileScreen extends StatefulWidget {
  final UserModel? profileData;

  const ProfileScreen({super.key, this.profileData});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final FirebaseCloudStorage _notesService;
  late final AuthServices _auth;
  late final Stream<Iterable<UserModel>> _userStream;
  String? get userId => _auth.currentUser == null ? "" : _auth.currentUser!.id;

  TextEditingController nameController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController addressController = TextEditingController();
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  Iterable<UserModel> userData = [];
  late ValueNotifier<File?> _imageFile;
  late ValueNotifier<String> _imageUrl;
  late ValueNotifier<UploadTask?> _task;
  double progress = 0.0;

  @override
  void initState() {
    super.initState();
    _auth = getIt<AuthServices>();
    _notesService = getIt<FirebaseCloudStorage>();
    _imageFile = ValueNotifier<File?>(null);
    _imageUrl = ValueNotifier<String>(widget.profileData?.profileImage ?? "");
    _task = ValueNotifier<UploadTask?>(null);
    _userStream = _notesService.userData(ownerUserId: userId ?? "");

    if (widget.profileData != null) {
      userData = [widget.profileData!];
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  void dispose() {
    addressController.dispose();
    nameController.dispose();
    phoneController.dispose();
    _imageFile.dispose();
    _imageUrl.dispose();
    _task.dispose();
    super.dispose();
  }

  Future<void> addImage(BuildContext context) async {
    try {
      final result = await Utils.addImage(context);

      if (result != null) {
        final oldUrl = _imageUrl.value;
        if (oldUrl.isNotEmpty) {
          try {
            await _notesService.deleteFile(oldUrl);
          } catch (e) {
            log('Could not delete old profile image: $e');
          }
        }
        _imageFile.value = File(result.path);
        await uploadImage();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to select or upload image: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _updateUser() async {
    final docId =
        userData.isNotEmpty && userData.first.documentId?.isNotEmpty == true
            ? userData.first.documentId!
            : (userId?.isNotEmpty == true ? userId! : "");
    if (docId.isEmpty) return;

    final existingUser = userData.isNotEmpty ? userData.first : null;
    final name = nameController.text.trim().isNotEmpty
        ? nameController.text.trim()
        : (existingUser?.name?.isNotEmpty == true
            ? existingUser!.name!
            : (_auth.currentUser?.email.split('@').first ?? "User"));
    final address = addressController.text.trim().isNotEmpty
        ? addressController.text.trim()
        : (existingUser?.address ?? "");
    final phone = phoneController.text.trim().isNotEmpty
        ? phoneController.text.trim()
        : (existingUser?.phone ?? "");
    final profileUrl = _imageUrl.value;

    try {
      await _notesService.updateUser(
        documentId: docId,
        name: name,
        address: address,
        phone: phone,
        profileUrl: profileUrl,
      );
    } catch (_) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(docId).set({
          'full_name': name,
          'profile_image': profileUrl,
          'phone': phone,
          'address': address,
          'user_id': docId,
          'created_date': DateTime.now().toIso8601String(),
          'updated_date': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      } catch (e) {
        log('Failed to set user profile image: $e');
      }
    }
  }

  Future<void> uploadImage() async {
    if (_imageFile.value == null) return;
    try {
      final fileName =
          '${userId}_${DateTime.now().millisecondsSinceEpoch}${p.extension(_imageFile.value!.path)}';
      _task.value =
          _notesService.uploadFile(fileName, _imageFile.value!, fromUser: true);

      if (_task.value == null) return;
      final snapshot = await _task.value!.whenComplete(() {});
      final urlDownload = await snapshot.ref.getDownloadURL();
      _imageUrl.value = urlDownload;
      _updateUser();
    } catch (e) {
      log('Error uploading profile image: $e');
      rethrow;
    }
  }

  void _showEditDialog() {
    if (userData.isEmpty) return;
    addressController.text = userData.first.address ?? "";
    nameController.text = userData.first.name ?? "";
    phoneController.text = userData.first.phone ?? "";

    showDialog(
      context: context,
      builder: (context) {
        return EditProfileDialog(
          addressController: addressController,
          nameController: nameController,
          phoneController: phoneController,
          formKey: formKey,
          onUpdate: () {
            FocusScope.of(context).unfocus();
            context.pop();
            _updateUser();
          },
        );
      },
    );
  }

  Widget _buildAnimatedItem({
    required int index,
    required Widget child,
    double slideOffset = 24.0,
  }) {
    return StaggeredEntrance(
      index: index,
      slideOffset: slideOffset,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = theme.colorScheme.surface;
    final shadowColor = theme.colorScheme.shadow;
    final outlineColor = theme.colorScheme.outline;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Profile',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.primaryColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<Iterable<UserModel>>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            userData = snapshot.data!;
            final fetchedImg = userData.first.profileImage ?? "";
            if (fetchedImg.isNotEmpty &&
                _imageUrl.value != fetchedImg &&
                _imageFile.value == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _imageUrl.value = fetchedImg;
                }
              });
            }
          }

          final currentUser =
              userData.isNotEmpty ? userData.first : widget.profileData;
          final userName = currentUser?.name?.isNotEmpty == true
              ? currentUser!.name!
              : (_auth.currentUser?.email.isNotEmpty == true
                  ? _auth.currentUser!.email.split('@').first
                  : "User");
          final userEmail = currentUser?.email?.isNotEmpty == true
              ? currentUser!.email!
              : (_auth.currentUser?.email ?? "");
          final userPhone = currentUser?.phone ?? "";
          final userAddress = currentUser?.address ?? "";
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // Upload progress bar with smooth fade animation
                ValueListenableBuilder<UploadTask?>(
                  valueListenable: _task,
                  builder: (context, task, _) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: task != null
                          ? buildUploadStatus(task)
                          : const SizedBox.shrink(),
                    );
                  },
                ),

                SizedBox(height: 16.h),

                // Staggered Item 0: Avatar with Name Initials
                _buildAnimatedItem(
                  index: 0,
                  slideOffset: 32.0,
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Ambient decorative glow ring
                        Container(
                          width: 128.r,
                          height: 128.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                theme.colorScheme.primary,
                                theme.colorScheme.secondary,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.35),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                        ),

                        // Main Avatar Circle with Initials
                        Container(
                          width: 120.r,
                          height: 120.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.surface,
                            border: Border.all(
                              color: theme.scaffoldBackgroundColor,
                              width: 4,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _getInitials(userName),
                              style: TextStyle(
                                fontSize: 38.sp,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16.h),

                // Staggered Item 1: User Name & Email Headline
                _buildAnimatedItem(
                  index: 1,
                  child: Column(
                    children: [
                      Text(
                        userName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        userEmail.isNotEmpty ? userEmail : "No email available",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 16.h),

                // Staggered Item 2: Edit Details Pill Button
                _buildAnimatedItem(
                  index: 2,
                  child: OutlinedButton.icon(
                    onPressed: _showEditDialog,
                    icon: Icon(
                      Icons.tune_rounded,
                      size: 16.r,
                      color: theme.colorScheme.primary,
                    ),
                    label: Text(
                      'Edit Details',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 8.h,
                      ),
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 24.h),

                // Staggered Item 3: Personal Information Card Container
                _buildAnimatedItem(
                  index: 3,
                  slideOffset: 36.0,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20.r),
                        border: Border.all(
                          color: outlineColor.withValues(alpha: 0.15),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: shadowColor,
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
                            child: Text(
                              'Personal Information',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: outlineColor.withValues(alpha: 0.1),
                          ),

                          // Full Name Tile
                          _buildInfoTile(
                            context: context,
                            icon: Icons.person_outline_rounded,
                            label: 'Full Name',
                            value: userName,
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 56.w,
                            color: outlineColor.withValues(alpha: 0.1),
                          ),

                          // Email Tile
                          _buildInfoTile(
                            context: context,
                            icon: Icons.email_outlined,
                            label: 'Email Address',
                            value: userEmail.isNotEmpty ? userEmail : 'Not set',
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 56.w,
                            color: outlineColor.withValues(alpha: 0.1),
                          ),

                          // Phone Tile
                          _buildInfoTile(
                            context: context,
                            icon: Icons.phone_outlined,
                            label: 'Phone Number',
                            value: userPhone.isNotEmpty ? userPhone : 'Not set',
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 56.w,
                            color: outlineColor.withValues(alpha: 0.1),
                          ),

                          // Address Tile
                          _buildInfoTile(
                            context: context,
                            icon: Icons.location_on_outlined,
                            label: 'Address',
                            value: userAddress.isNotEmpty
                                ? userAddress
                                : 'Not set',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 32.h),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () {
        if (value.isNotEmpty && value != 'Not set') {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$label copied to clipboard',
                style: TextStyle(color: theme.colorScheme.onPrimary),
              ),
              backgroundColor: theme.colorScheme.primary,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                size: 20.r,
                color: theme.colorScheme.primary,
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.copy_rounded,
              size: 16.r,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildUploadStatus(UploadTask task) => StreamBuilder<TaskSnapshot>(
        stream: task.snapshotEvents,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final snap = snapshot.data!;
            progress = snap.bytesTransferred / snap.totalBytes;
            return progress == 1.0
                ? const SizedBox.shrink()
                : LinearProgressIndicator(
                    value: progress,
                    backgroundColor:
                        Theme.of(context).hintColor.withValues(alpha: 0.2),
                    color: Theme.of(context).colorScheme.primary,
                    minHeight: 4.h,
                  );
          } else {
            return SizedBox(height: 4.h);
          }
        },
      );
}
