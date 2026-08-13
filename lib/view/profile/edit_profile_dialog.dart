import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

class EditProfileDialog extends StatelessWidget {
  final TextEditingController? nameController;
  final TextEditingController? phoneController;
  final TextEditingController? addressController;
  final GlobalKey<FormState>? formKey;
  final VoidCallback? onUpdate;

  const EditProfileDialog({
    super.key,
    this.nameController,
    this.phoneController,
    this.addressController,
    this.formKey,
    this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final surfaceColor = theme.colorScheme.surface;
    final outlineColor = theme.colorScheme.outline;

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
      ),
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 20.h),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dialog Header
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.edit_note_rounded,
                        color: primaryColor,
                        size: 22.r,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        'Edit Profile',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        size: 20.r,
                      ),
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: outlineColor.withValues(alpha: 0.1),
                ),
                SizedBox(height: 20.h),

                // Full Name Field
                _buildFieldLabel(context, 'Full Name'),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: nameController,
                  keyboardType: TextInputType.name,
                  style: theme.textTheme.bodyMedium,
                  validator: (value) => validateField(
                    context: context,
                    value: value ?? '',
                    fieldName: 'Full Name',
                  ),
                  decoration: _buildInputDecoration(
                    context: context,
                    hintText: 'Enter your full name',
                    icon: Icons.person_outline_rounded,
                  ),
                ),
                SizedBox(height: 16.h),

                // Phone Field
                _buildFieldLabel(context, 'Phone Number'),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: theme.textTheme.bodyMedium,
                  validator: (value) => validateField(
                    context: context,
                    value: value ?? '',
                    fieldName: 'Phone Number',
                  ),
                  decoration: _buildInputDecoration(
                    context: context,
                    hintText: 'Enter your phone number',
                    icon: Icons.phone_outlined,
                  ),
                ),
                SizedBox(height: 16.h),

                // Address Field
                _buildFieldLabel(context, 'Address'),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: addressController,
                  keyboardType: TextInputType.streetAddress,
                  style: theme.textTheme.bodyMedium,
                  validator: (value) => validateField(
                    context: context,
                    value: value ?? '',
                    fieldName: 'Address',
                  ),
                  decoration: _buildInputDecoration(
                    context: context,
                    hintText: 'Enter your address',
                    icon: Icons.location_on_outlined,
                  ),
                ),
                SizedBox(height: 24.h),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          side: BorderSide(
                            color: outlineColor.withValues(alpha: 0.3),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onPressed: () => context.pop(),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: theme.colorScheme.onPrimary,
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onPressed: () {
                          if (formKey?.currentState?.validate() ?? true) {
                            onUpdate?.call();
                          }
                        },
                        child: Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required BuildContext context,
    required String hintText,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final outlineColor = theme.colorScheme.outline;

    return InputDecoration(
      hintText: hintText,
      hintStyle: theme.textTheme.bodyMedium?.copyWith(
        color: theme.hintColor.withValues(alpha: 0.6),
      ),
      prefixIcon: Icon(
        icon,
        size: 20.r,
        color: primaryColor,
      ),
      filled: true,
      fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.04),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: outlineColor.withValues(alpha: 0.2),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: outlineColor.withValues(alpha: 0.2),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: primaryColor,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: theme.colorScheme.error,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: theme.colorScheme.error,
          width: 1.5,
        ),
      ),
    );
  }
}
