import 'dart:developer';

import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/helpers/loading/loading_screen.dart';
import 'package:notester/presentation/cubits/auth/auth_cubit.dart';
import 'package:notester/presentation/cubits/auth/auth_state.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/auth_exceptions.dart';
import 'package:notester/utils/dialogs/error_dialog.dart';
import 'package:notester/utils/skeleton_extension.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';
import 'package:notester/widgets/logo_widget.dart';

class LoginScreen extends StatefulWidget {
  final String message;
  const LoginScreen({super.key, this.message = ""});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  late ValueNotifier<bool> _obscureText;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  void toggle() {
    _obscureText.value = !_obscureText.value;
  }

  @override
  void initState() {
    _obscureText = ValueNotifier<bool>(true);
    if (widget.message.isNotEmpty) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => Utils.displaySnackbar(context: context, message: widget.message),
      );
    }
    _passwordController.addListener(() {
      setState(() {});
    });
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      context.read<AuthCubit>().initialize();
    });
  }

  @override
  void dispose() {
    _obscureText.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredItem({required int index, required Widget child}) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('login_anim_$index'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 350 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, (1.0 - value) * 24),
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return RemoveFocus(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          SystemChannels.platform.invokeMethod('SystemNavigator.pop');
        },
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            child: BlocConsumer<AuthCubit, AuthState>(
              listener: (context, state) async {
                if (state.isLoading) {
                  LoadingScreen().show(
                    context: context,
                    text: state.loadingText ?? "Please wait a moment",
                  );
                } else {
                  LoadingScreen().hide();
                }

                if (state is AuthStateLoggedIn) {
                  context.go(AppRoutes.notes);
                } else if (state is AuthStateNeedsVerification) {
                  context.pushReplacement(AppRoutes.verifyEmail);
                }

                if (state is AuthStateLoggedOut) {
                  if (state.exception is UserNotFoundException) {
                    await showErrorDialog(
                      context,
                      "Cannot find user with the entered credentials.",
                    );
                  } else if (state.exception is WrongPasswordAuthException) {
                    await showErrorDialog(context, "Wrong credentials");
                  } else if (state.exception is GenericAuthException) {
                    log("ERROR: ${state.exception.runtimeType}");
                    await showErrorDialog(context, "Authentication Error");
                  }
                }
              },
              builder: (context, state) {
                if (state is AuthStateLoggedOut) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 24.h,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: 12.h),

                              // Header & Branding Section
                              _buildStaggeredItem(
                                index: 0,
                                child: Column(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(16.r),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.2),
                                          width: 2,
                                        ),
                                      ),
                                      child: LogoWidget(height: 72.h),
                                    ),
                                    SizedBox(height: 16.h),
                                    Text(
                                      "Welcome",
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      "Sign in to access your notes & tasks",
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.6),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: 28.h),

                              // Modern Form Card Container
                              _buildStaggeredItem(
                                index: 1,
                                child: Container(
                                  padding: EdgeInsets.all(20.r),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(24.r),
                                    border: Border.all(
                                      color: theme.colorScheme.outline
                                          .withValues(alpha: 0.15),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.colorScheme.shadow,
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Email Address",
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        SizedBox(height: 6.h),
                                        CustomTextEnterField(
                                          autovalidateMode: AutovalidateMode
                                              .onUserInteraction,
                                          textEditingController:
                                              _emailController,
                                          fillColor: isDark
                                              ? theme.scaffoldBackgroundColor
                                              : theme.colorScheme.surface,
                                          filled: true,
                                          hintText: "example@email.com",
                                          textInputType:
                                              TextInputType.emailAddress,
                                          style: theme.textTheme.bodyMedium,
                                          hintStyle: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: theme.hintColor,
                                          ),
                                          prefixIcon: Icon(
                                            Icons.email_outlined,
                                            color: theme.colorScheme.primary,
                                            size: 20.r,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: theme.colorScheme.outline
                                                  .withValues(alpha: 0.2),
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(14.r),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: theme.colorScheme.primary,
                                              width: 1.5,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(14.r),
                                          ),
                                          validator: (value) => validateEmail(
                                              context: context, value: value!),
                                        ),

                                        SizedBox(height: 16.h),

                                        Text(
                                          "Password",
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        SizedBox(height: 6.h),
                                        ValueListenableBuilder(
                                          valueListenable: _obscureText,
                                          builder: (context, value, child) =>
                                              CustomTextEnterField(
                                            textEditingController:
                                                _passwordController,
                                            autovalidateMode: AutovalidateMode
                                                .onUserInteraction,
                                            fillColor: isDark
                                                ? theme.scaffoldBackgroundColor
                                                : theme.colorScheme.surface,
                                            filled: true,
                                            hintText: "Enter your password",
                                            style: theme.textTheme.bodyMedium,
                                            textInputType:
                                                TextInputType.visiblePassword,
                                            obscureText: _obscureText.value,
                                            hintStyle: theme
                                                .textTheme.bodyMedium
                                                ?.copyWith(
                                              color: theme.hintColor,
                                            ),
                                            prefixIcon: Icon(
                                              Icons.lock_outline_rounded,
                                              color: theme.colorScheme.primary,
                                              size: 20.r,
                                            ),
                                            suffixIcon:
                                                _passwordController.text.isEmpty
                                                    ? const SizedBox.shrink()
                                                    : IconButton(
                                                        onPressed: toggle,
                                                        icon: Icon(
                                                          _obscureText.value
                                                              ? Icons
                                                                  .visibility_outlined
                                                              : Icons
                                                                  .visibility_off_outlined,
                                                          color: theme
                                                              .colorScheme
                                                              .primary,
                                                          size: 20.r,
                                                        ),
                                                      ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: theme.colorScheme.outline
                                                    .withValues(alpha: 0.2),
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(14.r),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color:
                                                    theme.colorScheme.primary,
                                                width: 1.5,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(14.r),
                                            ),
                                            validator: (value) =>
                                                validatePassword(
                                                    context: context,
                                                    value: value!),
                                          ),
                                        ),

                                        SizedBox(height: 8.h),

                                        // Forgot Password Align Right
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: () {
                                              context.push(
                                                  AppRoutes.forgotPassword);
                                            },
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            child: Text(
                                              "Forgot Password?",
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color:
                                                    theme.colorScheme.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 24.h),

                              // Primary Sign In Button
                              _buildStaggeredItem(
                                index: 2,
                                child: Container(
                                  width: double.infinity,
                                  height: 52.h,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14.r),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.3),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _authenticateWithEmailAndPassword(
                                            context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          theme.colorScheme.primary,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14.r),
                                      ),
                                    ),
                                    child: Text(
                                      "SIGN IN",
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 20.h),

                              // Divider Or Text
                              _buildStaggeredItem(
                                index: 3,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: theme.colorScheme.outline
                                            .withValues(alpha: 0.2),
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w),
                                      child: Text(
                                        "OR CONTINUE WITH",
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.4),
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: theme.colorScheme.outline
                                            .withValues(alpha: 0.2),
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: 20.h),

                              // Google Sign In Button Card
                              _buildStaggeredItem(
                                index: 4,
                                child: Container(
                                  width: double.infinity,
                                  height: 52.h,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                      color: theme.colorScheme.outline
                                          .withValues(alpha: 0.2),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.colorScheme.shadow,
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(14.r),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () =>
                                          _authenticateWithGoogle(context),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const FaIcon(
                                            FontAwesomeIcons.google,
                                            color: Color(0xFFEA4335),
                                            size: 18,
                                          ),
                                          SizedBox(width: 12.w),
                                          Text(
                                            "Sign in with Google",
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 28.h),

                              // Bottom Sign Up Register Navigation
                              _buildStaggeredItem(
                                index: 5,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Don't have an account? ",
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          context.push(AppRoutes.register),
                                      child: Text(
                                        "Sign Up",
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: 12.h),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }

                return Center(
                  child: Container(
                    height: 52.r,
                    width: 52.r,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                  ).asSkeleton(enabled: true),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _authenticateWithGoogle(BuildContext context) {
    FocusScope.of(context).unfocus();
    BlocProvider.of<AuthCubit>(context).googleSignIn();
  }

  void _authenticateWithEmailAndPassword(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      BlocProvider.of<AuthCubit>(context).login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }
}
