import 'dart:developer';

import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';
import 'package:notester/widgets/staggered_entrance.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  HelpScreenState createState() => HelpScreenState();
}

class HelpScreenState extends State<HelpScreen> {
  final TextEditingController _helpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _helpController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredItem({required int index, required Widget child}) {
    return StaggeredEntrance(
      index: index,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return RemoveFocus(
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.onSurface,
              size: 20.r,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              }
            },
          ),
          title: Text(
            "Help & Support",
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 16.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Hero Support Illustration Badge
                      _buildStaggeredItem(
                        index: 0,
                        child: Column(
                          children: [
                            Container(
                              padding: EdgeInsets.all(20.r),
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
                              child: Icon(
                                Icons.support_agent_rounded,
                                size: 54.r,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Text(
                              "How can we help?",
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              "Send us your questions, feedback, or bug reports and our team will get back to you.",
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.65),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 24.h),

                      // Form Container Card
                      _buildStaggeredItem(
                        index: 1,
                        child: Container(
                          padding: EdgeInsets.all(20.r),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: theme.colorScheme.outline
                                  .withValues(alpha: 0.15),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.shadow,
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.edit_note_rounded,
                                      color: theme.colorScheme.primary,
                                      size: 20.r,
                                    ),
                                    SizedBox(width: 8.w),
                                    Text(
                                      "Your Message",
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 10.h),
                                CustomTextEnterField(
                                  textEditingController: _helpController,
                                  maxLines: 3,
                                  fillColor: isDark
                                      ? theme.scaffoldBackgroundColor
                                      : theme.colorScheme.surface,
                                  filled: true,
                                  hintText:
                                      "Describe your issue or query in detail...",
                                  style: theme.textTheme.bodyMedium,
                                  hintStyle:
                                      theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.hintColor,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: theme.colorScheme.outline
                                          .withValues(alpha: 0.2),
                                    ),
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: theme.colorScheme.primary,
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 24.h),

                      // Quick FAQ Highlights
                      _buildStaggeredItem(
                        index: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Frequently Asked Questions",
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.sync_rounded,
                              title: "How does note syncing work?",
                              subtitle:
                                  "Your notes and checklists are securely backed up to Firebase Cloud in real time.",
                            ),
                            SizedBox(height: 8.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.group_add_rounded,
                              title: "How do I share a checklist?",
                              subtitle:
                                  "Open any checklist, tap 'Share Checklist', and enter your collaborator's email.",
                            ),
                            SizedBox(height: 8.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.folder_open_rounded,
                              title: "How do I organize notes into folders?",
                              subtitle:
                                  "Tap the Folders button on the notes screen to create custom folders and organize your notes.",
                            ),
                            SizedBox(height: 8.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.dark_mode_rounded,
                              title: "How do I switch to Dark Mode?",
                              subtitle:
                                  "Go to Settings -> Preferences and toggle the Dark Mode switch.",
                            ),
                            SizedBox(height: 8.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.picture_as_pdf_rounded,
                              title: "Can I export notes to PDF?",
                              subtitle:
                                  "Yes! Open any note options menu and select 'Export as PDF' to download or view.",
                            ),
                            SizedBox(height: 8.h),
                            _buildFaqTile(
                              context: context,
                              icon: Icons.lock_outline_rounded,
                              title: "Is my personal data secure?",
                              subtitle:
                                  "All user data is encrypted and accessible only by your authenticated account.",
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 20.h),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 16.h),
            child: Container(
              width: double.infinity,
              height: 52.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_helpController.text.trim().isNotEmpty) {
                    send();
                  } else {
                    Utils.displaySnackbar(
                      context: context,
                      message: "Please enter your query first",
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                icon: Icon(
                  Icons.send_rounded,
                  size: 18.r,
                  color: theme.colorScheme.onPrimary,
                ),
                label: Text(
                  "SUBMIT TICKET",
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
        ),
      ),
    );
  }

  Widget _buildFaqTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.all(14.r),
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
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> send() async {
    final Email email = Email(
      body: _helpController.text,
      subject: "Notester App Support Query",
      recipients: ["rojan.shr1996@gmail.com"],
    );

    try {
      await FlutterEmailSender.send(email);
      if (!mounted) return;
      Utils.displaySnackbar(
        context: context,
        message: "Email draft created successfully!",
      );
      _helpController.clear();
    } catch (error) {
      log(error.toString());
      if (!mounted) return;
      Utils.displaySnackbar(
        context: context,
        message: "Could not launch email app",
      );
    }
  }
}
