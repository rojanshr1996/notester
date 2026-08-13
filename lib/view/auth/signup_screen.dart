import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/helpers/loading/loading_screen.dart';
import 'package:notester/presentation/cubits/auth/auth_cubit.dart';
import 'package:notester/presentation/cubits/auth/auth_state.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/auth_exceptions.dart';
import 'package:notester/utils/dialogs/error_dialog.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';
import 'package:notester/widgets/logo_widget.dart';
import 'package:notester/widgets/safe_area_header.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  _SignupScreenState createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late ValueNotifier<bool> _obscureText;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  void toggle() {
    _obscureText.value = !_obscureText.value;
  }

  @override
  void initState() {
    _obscureText = ValueNotifier<bool>(true);
    _passwordController.addListener(() {
      setState(() {});
    });
    super.initState();
  }

  @override
  void dispose() {
    _obscureText.dispose();
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredItem({required int index, required Widget child}) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('signup_anim_$index'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 350 + index * 70),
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

    return SafeAreaHeader(
      child: RemoveFocus(
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: theme.colorScheme.onSurface,
                size: 20.r,
              ),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.login);
                }
              },
            ),
          ),
          body: BlocConsumer<AuthCubit, AuthState>(
            listener: (context, state) async {
              if (state.isLoading) {
                LoadingScreen().show(
                  context: context,
                  text: state.loadingText ?? "Please wait a moment",
                );
              } else {
                LoadingScreen().hide();
              }

              if (state is AuthStateRegistering) {
                if (state.exception is EmailInUseAuthException) {
                  await showErrorDialog(context, "Email is already in use");
                } else if (state.exception is WrongPasswordAuthException) {
                  await showErrorDialog(context, "Wrong password");
                } else if (state.exception is GenericAuthException) {
                  await showErrorDialog(context, "Failed to register");
                }
              }

              if (state is AuthStateLoggedIn) {
                if (!context.mounted) return;
                context.go(AppRoutes.notes);
              } else if (state is AuthStateNeedsVerification) {
                if (!context.mounted) return;
                context.pushReplacement(AppRoutes.verifyEmail);
              }
            },
            builder: (context, state) {
              if (state is AuthStateLoggedOut ||
                  state is AuthStateRegistering ||
                  state is AuthStateNeedsVerification) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 12.h,
                        ),
                        child: Column(
                          children: [
                            // Branding & Header
                            _buildStaggeredItem(
                              index: 0,
                              child: Column(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(14.r),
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
                                    child: LogoWidget(height: 64.h),
                                  ),
                                  SizedBox(height: 14.h),
                                  Text(
                                    "Create Account ✨",
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    "Join Notester to capture & organize notes",
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: 24.h),

                            // Modern Input Form Card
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
                                      // Full Name
                                      Text(
                                        "Full Name",
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                      CustomTextEnterField(
                                        autovalidateMode:
                                            AutovalidateMode.onUserInteraction,
                                        textEditingController: _nameController,
                                        fillColor: isDark
                                            ? theme.scaffoldBackgroundColor
                                            : theme.colorScheme.surface,
                                        filled: true,
                                        hintText: "John Doe",
                                        textInputType: TextInputType.text,
                                        style: theme.textTheme.bodyMedium,
                                        hintStyle: theme.textTheme.bodyMedium
                                            ?.copyWith(color: theme.hintColor),
                                        prefixIcon: Icon(
                                          Icons.person_outline_rounded,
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
                                        validator: (value) => validateField(
                                          context: context,
                                          value: value!,
                                          fieldName: "Name",
                                        ),
                                      ),

                                      SizedBox(height: 14.h),

                                      // Email Address
                                      Text(
                                        "Email Address",
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                      CustomTextEnterField(
                                        autovalidateMode:
                                            AutovalidateMode.onUserInteraction,
                                        textEditingController: _emailController,
                                        fillColor: isDark
                                            ? theme.scaffoldBackgroundColor
                                            : theme.colorScheme.surface,
                                        filled: true,
                                        hintText: "example@email.com",
                                        textInputType:
                                            TextInputType.emailAddress,
                                        style: theme.textTheme.bodyMedium,
                                        hintStyle: theme.textTheme.bodyMedium
                                            ?.copyWith(color: theme.hintColor),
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
                                          context: context,
                                          value: value!,
                                        ),
                                      ),

                                      SizedBox(height: 14.h),

                                      // Phone Number
                                      Text(
                                        "Phone Number",
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                      CustomTextEnterField(
                                        autovalidateMode:
                                            AutovalidateMode.onUserInteraction,
                                        textEditingController: _phoneController,
                                        fillColor: isDark
                                            ? theme.scaffoldBackgroundColor
                                            : theme.colorScheme.surface,
                                        filled: true,
                                        hintText: "Phone number",
                                        textInputType: TextInputType.phone,
                                        style: theme.textTheme.bodyMedium,
                                        hintStyle: theme.textTheme.bodyMedium
                                            ?.copyWith(color: theme.hintColor),
                                        prefixIcon: Icon(
                                          Icons.phone_outlined,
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
                                        validator: (value) => validateField(
                                          context: context,
                                          value: value!,
                                          fieldName: "Phone",
                                          maxCharacter: 10,
                                          minCharacter: 7,
                                        ),
                                      ),

                                      SizedBox(height: 14.h),

                                      // Password
                                      Text(
                                        "Password",
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                      ValueListenableBuilder(
                                        valueListenable: _obscureText,
                                        builder: (context, value, child) =>
                                            CustomTextEnterField(
                                          autovalidateMode: AutovalidateMode
                                              .onUserInteraction,
                                          textEditingController:
                                              _passwordController,
                                          fillColor: isDark
                                              ? theme.scaffoldBackgroundColor
                                              : theme.colorScheme.surface,
                                          filled: true,
                                          hintText: "Create password",
                                          style: theme.textTheme.bodyMedium,
                                          textInputType:
                                              TextInputType.visiblePassword,
                                          obscureText: _obscureText.value,
                                          hintStyle: theme.textTheme.bodyMedium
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
                                                        color: theme.colorScheme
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
                                              color: theme.colorScheme.primary,
                                              width: 1.5,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(14.r),
                                          ),
                                          validator: (value) =>
                                              validatePassword(
                                            context: context,
                                            value: value!,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: 24.h),

                            // Primary Action Button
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
                                      _createAccountWithEmailAndPassword(
                                          context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.colorScheme.primary,
                                    foregroundColor:
                                        theme.colorScheme.onPrimary,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  child: Text(
                                    "SIGN UP",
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

                            SizedBox(height: 24.h),

                            // Already Registered Navigation
                            _buildStaggeredItem(
                              index: 3,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Already registered? ",
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      if (context.canPop()) {
                                        context.pop();
                                      } else {
                                        context.go(AppRoutes.login);
                                      }
                                    },
                                    child: Text(
                                      "Sign In",
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: 16.h),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  void _createAccountWithEmailAndPassword(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      BlocProvider.of<AuthCubit>(context).signUp(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
      );
    }
  }
}
