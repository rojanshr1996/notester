import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/services/auth_services.dart';
import 'auth_state.dart';

/// Cubit responsible for managing user authentication state and operations.
class AuthCubit extends Cubit<AuthState> {
  final AuthServices authServices;

  /// Creates an [AuthCubit] with the required [authServices] dependency.
  AuthCubit({required this.authServices})
      : super(const AuthStateUninitialized(isLoading: true));

  Future<void> initialize() async {
    final user = authServices.currentUser;
    if (user == null) {
      emit(const AuthStateLoggedOut(exception: null, isLoading: false));
    } else if (!user.isEmailVerified) {
      emit(const AuthStateNeedsVerification(isLoading: false));
    } else {
      emit(AuthStateLoggedIn(user: user, isLoading: false));
    }
  }

  Future<void> login({required String email, required String password}) async {
    emit(const AuthStateLoggedOut(exception: null, isLoading: true));
    try {
      final user = await authServices.signIn(email: email, password: password);

      if (!user!.isEmailVerified) {
        emit(const AuthStateLoggedOut(exception: null, isLoading: false));
        emit(const AuthStateNeedsVerification(isLoading: false));
      } else {
        emit(const AuthStateLoggedOut(exception: null, isLoading: false));
        emit(AuthStateLoggedIn(user: user, isLoading: false));
      }
    } on Exception catch (e) {
      emit(AuthStateLoggedOut(
          exception: e,
          isLoading: false,
          loadingText: "Please wait while I log you in"));
    }
  }

  Future<void> signUp(
      {required String email,
      required String password,
      required String fullName,
      required String phone}) async {
    emit(const AuthStateLoggedOut(exception: null, isLoading: true));
    try {
      await authServices.signUp(
          email: email,
          password: password,
          fullName: fullName,
          phoneNumber: phone);
      authServices.sendEmailVerification();
      emit(const AuthStateNeedsVerification(isLoading: false));
    } on Exception catch (e) {
      emit(AuthStateRegistering(exception: e, isLoading: false));
      emit(const AuthStateLoggedOut(exception: null, isLoading: false));
    }
  }

  Future<void> logout() async {
    try {
      if (authServices.currentUser != null) {
        emit(AuthStateLoggedIn(
            user: authServices.currentUser!, isLoading: true));
      }
      await authServices.signOut();
      emit(const AuthStateLoggedOut(exception: null, isLoading: false));
    } on Exception catch (e) {
      emit(AuthStateLoggedOut(exception: e, isLoading: false));
    }
  }

  Future<void> sendEmailVerification() async {
    emit(const AuthStateLoading(isLoading: false));
    try {
      await authServices.sendEmailVerification();
      emit(state);
    } on Exception catch (e) {
      emit(AuthStateLoggedOut(exception: e, isLoading: false));
    }
  }

  Future<void> sendPasswordReset({String? email}) async {
    emit(const AuthStateLoggedOut(exception: null, isLoading: true));

    if (email == null) {
      return;
    }

    emit(const AuthStateForgotPassword(
        exception: null, hasSentEmail: false, isLoading: true));
    bool didSendEmail;
    Exception? exception;
    try {
      emit(const AuthStateForgotPassword(
          exception: null, hasSentEmail: false, isLoading: false));

      await authServices.sendPasswordReset(email: email);
      didSendEmail = true;
      exception = null;
      emit(AuthStateForgotPassword(
          exception: exception, hasSentEmail: didSendEmail, isLoading: false));
    } on Exception catch (e) {
      didSendEmail = false;
      exception = e;
      emit(AuthStateForgotPassword(
          exception: exception, hasSentEmail: didSendEmail, isLoading: false));
    }
  }

  Future<void> googleSignIn() async {
    emit(const AuthStateLoggedOut(exception: null, isLoading: true));
    try {
      final user = await authServices.googleLogIn();

      if (user != null) {
        if (!user.isEmailVerified) {
          emit(const AuthStateLoggedOut(exception: null, isLoading: false));
          emit(const AuthStateNeedsVerification(isLoading: false));
        } else {
          emit(const AuthStateLoggedOut(exception: null, isLoading: false));
          emit(AuthStateLoggedIn(user: user, isLoading: false));
        }
      } else {
        emit(const AuthStateLoggedOut(exception: null, isLoading: false));
      }
    } on Exception catch (e) {
      emit(AuthStateLoggedOut(exception: e, isLoading: false));
    }
  }
}
