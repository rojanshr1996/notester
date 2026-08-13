import 'package:flutter_bloc/flutter_bloc.dart';
import 'app_update_state.dart';

/// Cubit responsible for managing app update dialog state.
class AppUpdateCubit extends Cubit<AppUpdateState> {
  /// Creates an [AppUpdateCubit] instance with initial state.
  AppUpdateCubit() : super(AppUpdateState.initial());

  /// Emits state updates to show or hide the app update dialog.
  void showAppUpdateDialog(
      {required bool showUpdateDialog, required String key}) {
    emit(
      state.copyWith(commonAppStatus: CommonAppStatus.loading, screenKey: key),
    );
    emit(
      state.copyWith(
          commonAppStatus: CommonAppStatus.success,
          showUpdateDialog: showUpdateDialog),
    );
  }
}
