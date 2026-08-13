import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/app_update_screen.dart';
import 'package:notester/cubit/pdf_download/pdf_download_cubit.dart';
import 'package:notester/presentation/cubits/note_editor/note_editor_cubit.dart';
import 'package:notester/model/model.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/splash_screen.dart';
import 'package:notester/view/auth/email_verify_screen.dart';
import 'package:notester/view/auth/forgot_password_view.dart';
import 'package:notester/view/auth/login_screen.dart';
import 'package:notester/view/auth/signup_screen.dart';
import 'package:notester/view/checklists/checklists_screen.dart';
import 'package:notester/view/notes/create_update_notes_view.dart';
import 'package:notester/view/scratchpad/scratchpad_screen.dart';
import 'package:notester/view/notes/notes_screen.dart';
import 'package:notester/view/notes/pdf_viewer_screen.dart';
import 'package:notester/view/profile/profile_screen.dart';
import 'package:notester/view/settings/help_screen.dart';
import 'package:notester/view/settings/settings.dart';
import 'package:notester/widgets/enlarge_image.dart';
import 'package:notester/view/notes/folder_management_screen.dart';

import 'package:notester/view/notes/tag_selection_screen.dart';
import 'package:notester/view/notes/tags_filter_screen.dart';

import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/view/checklists/create_update_checklist_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyEmail = '/verify_email';
  static const String forgotPassword = '/forgot_password';
  static const String notes = '/notes';
  static const String checklists = '/checklists';
  static const String createUpdateNote = '/create_update_note';
  static const String createUpdateChecklist = '/create_update_checklist';
  static const String pdfView = '/pdf_view';
  static const String enlargeImage = '/enlarge_image';
  static const String notesImage = '/notes/image';
  static const String settings = '/settings';
  static const String profile = '/profile';
  static const String help = '/help';
  static const String scratchpad = '/scratchpad';
  static const String appUpdateScreen = '/app_update';
  static const String folders = '/folders';
  static const String tagsFilter = '/tags_filter';
  static const String tagSelection = '/tag_selection';
}

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginScreen(message: state.extra as String? ?? '')),
    GoRoute(
        path: '/register', builder: (context, state) => const SignupScreen()),
    GoRoute(
        path: '/verify_email',
        builder: (context, state) => const EmailVerifyScreen()),
    GoRoute(
        path: '/forgot_password',
        builder: (context, state) => const ForgotPasswordView()),
    GoRoute(path: '/notes', builder: (context, state) => const NotesScreen()),
    GoRoute(
        path: '/checklists',
        builder: (context, state) => const ChecklistsScreen()),
    GoRoute(
      path: '/create_update_checklist',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: CreateUpdateChecklistScreen(
          checklist: state.extra as CloudChecklist?,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slideTween = Tween<Offset>(
            begin: const Offset(0.0, 0.08),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic));

          final fadeTween = Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeOut));

          return SlideTransition(
            position: animation.drive(slideTween),
            child: FadeTransition(
              opacity: animation.drive(fadeTween),
              child: child,
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '/create_update_note',
      builder: (context, state) {
        final note = state.extra as CloudNote?;
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => PdfDownloadCubit()),
            BlocProvider(
                create: (_) => NoteEditorCubit(initialContent: note?.text)),
          ],
          child: CreateUpdateNoteView(note: note),
        );
      },
    ),
    GoRoute(
        path: '/pdf_view',
        builder: (context, state) =>
            PdfViewerScreen(arguments: state.extra as Args)),
    GoRoute(
        path: '/enlarge_image',
        builder: (context, state) =>
            EnlargeImage(imageArgs: state.extra as ImageArgs)),
    GoRoute(
        path: '/notes/image',
        builder: (context, state) =>
            EnlargeImage(imageArgs: state.extra as ImageArgs)),
    GoRoute(path: '/settings', builder: (context, state) => const Settings()),
    GoRoute(
        path: '/profile',
        builder: (context, state) =>
            ProfileScreen(profileData: state.extra as UserModel?)),
    GoRoute(path: '/help', builder: (context, state) => const HelpScreen()),
    GoRoute(
        path: '/scratchpad',
        builder: (context, state) => const ScratchpadScreen()),
    GoRoute(
        path: '/app_update',
        builder: (context, state) => const AppUpdateScreen()),
    GoRoute(
        path: '/folders',
        builder: (context, state) => const FolderManagementScreen()),
    GoRoute(
      path: '/tags_filter',
      pageBuilder: (context, state) => CustomTransitionPage<String>(
        key: state.pageKey,
        child: TagsFilterScreen(
          initialSelectedTag: state.extra as String?,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slideTween = Tween<Offset>(
            begin: const Offset(0.0, 0.08),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic));

          final fadeTween = Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeOut));

          return SlideTransition(
            position: animation.drive(slideTween),
            child: FadeTransition(
              opacity: animation.drive(fadeTween),
              child: child,
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '/tag_selection',
      pageBuilder: (context, state) => CustomTransitionPage<List<String>>(
        key: state.pageKey,
        child: TagSelectionScreen(
          initialSelectedTags: (state.extra as List<String>?) ?? [],
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slideTween = Tween<Offset>(
            begin: const Offset(0.0, 0.08),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic));

          final fadeTween = Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeOut));

          return SlideTransition(
            position: animation.drive(slideTween),
            child: FadeTransition(
              opacity: animation.drive(fadeTween),
              child: child,
            ),
          );
        },
      ),
    ),
  ],
);
