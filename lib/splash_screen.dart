import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/presentation/cubits/app_update/app_update_cubit.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/notester_remote_config_service.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/widgets/simple_circular_loader.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool isAuthenticated = false;
  bool isNewerVersion = true;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  Future<void> showAppUpdateStatus() async {
    if (!mounted) return;
    final appUpdateBloc = BlocProvider.of<AppUpdateCubit>(context);
    final appVersion = getIt.get<NotesterPackageInfo>().version;
    final appMinVersion = NotesterRemoteConfigService().getAppMinimumVersion();
    log('APP VERSION: $appVersion --> $appMinVersion');

    if (appUpdateBloc.state.showUpdateDialog == true) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      if (Platform.isAndroid) {
        isNewerVersion = Utils.isNewerVersion(
            appVersion, appMinVersion.androidRequiredMinVersion);
      } else if (Platform.isIOS) {
        isNewerVersion = Utils.isNewerVersion(
            appVersion, appMinVersion.iosRequiredMinVersion);
      }

      log('IS NEWER VERSION: $isNewerVersion');
    }
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeIn),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await showAppUpdateStatus();
      navigate();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void navigate() async {
    Future.delayed(const Duration(milliseconds: 1400), () async {
      if (mounted) {
        if (isNewerVersion) {
          context.go(AppRoutes.login);
        } else {
          context.go(AppRoutes.appUpdateScreen);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            // Background Ambient Glow
            Positioned(
              top: -80.h,
              left: MediaQuery.of(context).size.width * 0.2,
              child: Container(
                width: 250.r,
                height: 250.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      blurRadius: 90,
                      spreadRadius: 20,
                    ),
                  ],
                ),
              ),
            ),

            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32.w),
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return FadeTransition(
                      opacity: _fadeAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Glowing Brand Logo Container
                              Container(
                                padding: EdgeInsets.all(24.r),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.2),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.2),
                                      blurRadius: 24,
                                      spreadRadius: 4,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/notesterLogoTransparent.png',
                                  height: 100.r,
                                  width: 100.r,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(height: 24.h),

                              // App Name Title
                              Text(
                                "Notester",
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              SizedBox(height: 8.h),

                              // Subtitle Tagline
                              Text(
                                "Your Personal Workspace & Notes Companion",
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                  letterSpacing: 0.2,
                                ),
                              ),
                              SizedBox(height: 36.h),

                              // Sleek Circular Loader
                              const SimpleCircularLoader(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
