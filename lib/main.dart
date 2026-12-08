import 'dart:async';
import 'dart:developer';
import 'dart:ui';

import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/presentation/cubits/app_update/app_update_cubit.dart';
import 'package:notester/presentation/cubits/auth/auth_cubit.dart';
import 'package:notester/presentation/cubits/theme/theme_cubit.dart';
import 'package:notester/presentation/cubits/theme/theme_state.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/ad_service.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/fcm_services.dart';
import 'package:notester/services/notester_remote_config_service.dart';
import 'package:notester/utils/app_colors.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp();
    await initServiceLocator();
    try {
      await getIt<AdService>().initialize();
    } catch (e) {
      log('AdService initialization failed: $e');
    }
    try {
      await getIt<NotificationService>().initialize();
    } catch (e) {
      log('NotificationService initialization failed: $e');
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await NotesterRemoteConfigService.initialize();
    await getIt.get<NotesterPackageInfo>().initialize();
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    runApp(
      ClarityWidget(
        app: const MyApp(),
        clarityConfig: ClarityConfig(
          projectId: 'zpxnbb4cmb',
        ),
      ),
    );
  }, (error, stackTrace) {
    log('This is a pure Dart error: $error --> $stackTrace');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => AuthCubit(
            authServices: getIt<AuthServices>(),
          ),
        ),
        BlocProvider(create: (context) => AppUpdateCubit()),
        BlocProvider(
          create: (context) => ThemeCubit(
            darkThemePreference: DarkThemePreference(),
          ),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, state) {
          return ScreenUtilInit(
            designSize: const Size(450, 962),
            child: MaterialApp.router(
              routerConfig: appRouter,
              debugShowCheckedModeBanner: false,
              title: 'Notester',
              themeMode: state.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
              theme: state.isDarkTheme
                  ? ThemeClass.darkTheme
                  : ThemeClass.lightTheme,
              darkTheme: state.isDarkTheme
                  ? ThemeClass.darkTheme
                  : ThemeClass.darkTheme,
              localizationsDelegates: const [
                FlutterQuillLocalizations.delegate,
              ],
            ),
          );
        },
      ),
    );
  }
}
