import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/model/model.dart';
import 'package:notester/presentation/cubits/auth/auth_cubit.dart';
import 'package:notester/presentation/cubits/auth/auth_state.dart';
import 'package:notester/presentation/cubits/theme/theme_cubit.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/services/notester_remote_config_service.dart';
import 'package:notester/utils/constants.dart';
import 'package:notester/utils/dialogs/logout_dialog.dart';
import 'package:notester/widgets/about_text_dialog.dart';
import 'package:notester/widgets/logo_widget.dart';
import 'package:notester/widgets/settings_user_header.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:notester/widgets/staggered_entrance.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _light = false;
  late final FirebaseCloudStorage _notesService;
  late final AuthServices _auth;
  late final Stream<Iterable<UserModel>> _userStream;
  String? _cachedName;
  String? _cachedProfilePic;

  String? get userId => _auth.currentUser == null ? "" : _auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _auth = getIt<AuthServices>();
    _notesService = getIt<FirebaseCloudStorage>();
    _userStream = _notesService.userData(ownerUserId: userId ?? '');

    final email = _auth.currentUser?.email ?? '';
    if (email.isNotEmpty) {
      final nameFromEmail = email.split('@').first;
      if (nameFromEmail.isNotEmpty) {
        _cachedName =
            nameFromEmail[0].toUpperCase() + nameFromEmail.substring(1);
      }
    }
  }

  void onToggleDarkMode(BuildContext context) {
    setState(() {
      _light = !_light;
    });

    context.read<ThemeCubit>().toggleTheme(_light);
  }

  Widget _buildStaggeredItem({required int index, required Widget child}) {
    return StaggeredEntrance(
      index: index,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appVersion = getIt.get<NotesterPackageInfo>().versionWithoutBuild;
    final theme = Theme.of(context);
    final cardColor = theme.colorScheme.surface;
    final shadowColor = theme.colorScheme.shadow;
    final outlineColor = theme.colorScheme.outline;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.primaryColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthStateLoggedOut) {
            if (context.mounted) {
              context.go(AppRoutes.login);
            }
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Profile Card Header
                  _buildStaggeredItem(
                    index: 0,
                    child: _buildUserHeader(context),
                  ),

                  SizedBox(height: 20.h),

                  // Section 1: Preferences
                  _buildSectionHeader('Preferences'),
                  SizedBox(height: 8.h),
                  _buildStaggeredItem(
                    index: 1,
                    child: _buildGroupedCard(
                      children: [
                        _buildSettingsTile(
                          icon: context.read<ThemeCubit>().state.isDarkTheme
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          title: 'Dark Mode',
                          trailing: Switch(
                            value: context.read<ThemeCubit>().state.isDarkTheme,
                            onChanged: (value) {
                              context.read<ThemeCubit>().toggleTheme(value);
                            },
                            activeThumbColor: theme.colorScheme.onPrimary,
                            activeTrackColor: theme.colorScheme.primary,
                            trackOutlineColor: WidgetStateProperty.all(
                              theme.colorScheme.outline,
                            ),
                            trackOutlineWidth: WidgetStateProperty.all(1.5),
                          ),
                          onTap: () => onToggleDarkMode(context),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

                  // Section 2: Help & Information
                  _buildSectionHeader('Support & Legal'),
                  SizedBox(height: 8.h),
                  _buildStaggeredItem(
                    index: 2,
                    child: _buildGroupedCard(
                      children: [
                        _buildSettingsTile(
                          icon: Icons.info_outline_rounded,
                          title: 'About Notester',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => const AboutTextDialog(),
                            );
                          },
                        ),
                        _buildDivider(),
                        _buildSettingsTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Help & Support',
                          onTap: () => context.push(AppRoutes.help),
                        ),
                        _buildDivider(),
                        _buildSettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Policy',
                          onTap: () => openPrivacyPolicy(url: privacyPolicyUrl),
                        ),
                        _buildDivider(),
                        _buildSettingsTile(
                          icon: Icons.description_outlined,
                          title: 'Terms & Conditions',
                          onTap: () => openPrivacyPolicy(url: termsUrl),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

                  // Section 3: Account Actions
                  _buildSectionHeader('Account'),
                  SizedBox(height: 8.h),
                  _buildStaggeredItem(
                    index: 3,
                    child: _buildGroupedCard(
                      children: [
                        _buildSettingsTile(
                          icon: Icons.logout_rounded,
                          title: 'Logout',
                          isDestructive: true,
                          onTap: () async {
                            final shouldLogOut =
                                await showLogoutDialog(context);
                            if (shouldLogOut) {
                              final sharedPreferences =
                                  await SharedPreferences.getInstance();
                              sharedPreferences.setBool(
                                  "notificationSent", false);
                              FirebaseMessaging.instance
                                  .unsubscribeFromTopic("Reminders");
                              if (!context.mounted) return;
                              BlocProvider.of<AuthCubit>(context).logout();
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 28.h),

                  // App Version Footer Card
                  _buildStaggeredItem(
                    index: 4,
                    child: Container(
                      padding: EdgeInsets.all(16.r),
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
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: const LogoWidget(
                              path: "assets/notesterIcon.png",
                              width: 38,
                              boxFit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(width: 14.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appName.toUpperCase(),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  "Version $appVersion",
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 24.h),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserHeader(BuildContext context) {
    return StreamBuilder<Iterable<UserModel>>(
      stream: _userStream,
      builder: (context, snapshot) {
        UserModel? userDoc;
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          userDoc = snapshot.data!.first;
          if (userDoc.name != null && userDoc.name!.isNotEmpty) {
            _cachedName = userDoc.name;
          }
          if (userDoc.profileImage != null) {
            _cachedProfilePic = userDoc.profileImage;
          }
        }

        final displayName = _cachedName ?? 'User';
        final profilePic = _cachedProfilePic ?? '';

        return SettingsUserHeader(
          userName: displayName,
          profilePic: profilePic,
          onImageTap: () {
            if (profilePic.isNotEmpty) {
              context.push(
                AppRoutes.enlargeImage,
                extra: ImageArgs(imageUrl: profilePic),
              );
            } else {
              context.push(AppRoutes.profile, extra: userDoc);
            }
          },
          onPressed: () {
            context.push(AppRoutes.profile, extra: userDoc);
          },
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: 4.w),
      child: Text(
        title,
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  Widget _buildGroupedCard({required List<Widget> children}) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    final iconBgColor = isDestructive
        ? theme.colorScheme.error.withValues(alpha: 0.1)
        : theme.colorScheme.primary.withValues(alpha: 0.1);
    final iconColor =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;
    final textColor =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.onSurface;

    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      leading: Container(
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: iconBgColor,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Icon(
          icon,
          size: 20.r,
          color: iconColor,
        ),
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      trailing: trailing ??
          Icon(
            Icons.chevron_right_rounded,
            size: 20.r,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
    );
  }

  Widget _buildDivider() {
    final theme = Theme.of(context);
    return Divider(
      height: 1,
      thickness: 1,
      indent: 52.w,
      color: theme.colorScheme.outline.withValues(alpha: 0.1),
    );
  }

  Future<void> openPrivacyPolicy({required String url}) async {
    if (!await launchUrl(Uri.parse(url))) {
      throw 'Could not launch $url';
    }
  }
}
