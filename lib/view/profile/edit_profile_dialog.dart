import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';

class EditProfileDialog extends StatelessWidget {
  final TextEditingController? nameController;
  final TextEditingController? phoneController;
  final TextEditingController? addressController;
  final GlobalKey<FormState>? formKey;
  final VoidCallback? onUpdate;

  const EditProfileDialog(
      {super.key,
      this.nameController,
      this.phoneController,
      this.addressController,
      this.formKey,
      this.onUpdate});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 30, 10, 30),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: Stack(
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          boxShadow: [
                            BoxShadow(
                                color: Theme.of(context).colorScheme.shadow,
                                blurRadius: 8,
                                offset: const Offset(0, 3)),
                          ],
                          borderRadius: BorderRadius.circular(5.0),
                        ),
                      ),
                      CustomTextEnterField(
                        textEditingController: nameController,
                        label: Text("Full Name",
                            style: Theme.of(context).textTheme.bodyMedium),
                        textInputType: TextInputType.text,
                        style: Theme.of(context).textTheme.bodyMedium,
                        hintStyle: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).hintColor),
                        validator: (value) => validateField(
                            context: context, value: value!, fieldName: "Name"),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary)),
                        enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide.none),
                        disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(0)),
                        focusedErrorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                        errorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: Stack(
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          boxShadow: [
                            BoxShadow(
                                color: Theme.of(context).colorScheme.shadow,
                                blurRadius: 8,
                                offset: const Offset(0, 3)),
                          ],
                          borderRadius: BorderRadius.circular(5.0),
                        ),
                      ),
                      CustomTextEnterField(
                        textEditingController: phoneController,
                        label: Text("Phone Number",
                            style: Theme.of(context).textTheme.bodyMedium),
                        textInputType: TextInputType.phone,
                        style: Theme.of(context).textTheme.bodyMedium,
                        hintStyle: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).hintColor),
                        validator: (value) => validateField(
                            context: context, value: value!, fieldName: "Name"),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary)),
                        enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide.none),
                        disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(0)),
                        focusedErrorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                        errorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: Stack(
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          boxShadow: [
                            BoxShadow(
                                color: Theme.of(context).colorScheme.shadow,
                                blurRadius: 8,
                                offset: const Offset(0, 3)),
                          ],
                          borderRadius: BorderRadius.circular(5.0),
                        ),
                      ),
                      CustomTextEnterField(
                        textEditingController: addressController,
                        label: Text("Address",
                            style: Theme.of(context).textTheme.bodyMedium),
                        textInputType: TextInputType.text,
                        style: Theme.of(context).textTheme.bodyMedium,
                        hintStyle: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).hintColor),
                        validator: (value) => validateField(
                            context: context,
                            value: value!,
                            fieldName: "Address"),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.primary)),
                        enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide.none),
                        disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(0)),
                        focusedErrorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                        errorBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: CustomButton(
                    title: "UPDATE",
                    borderRadius: BorderRadius.circular(5),
                    splashBorderRadius: BorderRadius.circular(5),
                    buttonColor:
                        Theme.of(context).buttonTheme.colorScheme?.primary,
                    onPressed: onUpdate,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
