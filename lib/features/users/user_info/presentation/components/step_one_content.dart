import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:joby/core/helpers/job_suggestions.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/autocomplete_text_field.dart';

class StepOneContent extends StatefulWidget {
  const StepOneContent({
    super.key,
    required this.backgroundImage,
    required this.pickedAvatarFile,
    required this.onTapPickAvatar,
    required this.nameController,
    required this.jobCategoryController,
    required this.jobTitleController,
  });
  final ImageProvider<Object>? backgroundImage;
  final File? pickedAvatarFile;
  final void Function() onTapPickAvatar;
  final TextEditingController nameController;
  final TextEditingController jobCategoryController;
  final TextEditingController jobTitleController;

  @override
  State<StepOneContent> createState() => _StepOneContentState();
}

class _StepOneContentState extends State<StepOneContent> {
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _syncCategoryFromController(clearInvalidTitle: true);
    widget.jobCategoryController.addListener(_onCategoryControllerChanged);
  }

  @override
  void dispose() {
    widget.jobCategoryController.removeListener(_onCategoryControllerChanged);
    super.dispose();
  }

  void _onCategoryControllerChanged() {
    _syncCategoryFromController(clearInvalidTitle: true, notify: true);
  }

  void _syncCategoryFromController({
    bool clearInvalidTitle = false,
    bool notify = false,
  }) {
    final text = widget.jobCategoryController.text.trim();
    final validCategory = JobSuggestions.categories.contains(text)
        ? text
        : null;

    if (validCategory == _selectedCategory) return;

    _selectedCategory = validCategory;
    if (clearInvalidTitle && widget.jobTitleController.text.isNotEmpty) {
      final validTitles = JobSuggestions.titlesForCategory(validCategory);
      if (!validTitles.contains(widget.jobTitleController.text.trim())) {
        widget.jobTitleController.clear();
      }
    }

    if (notify && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasValidCategory = _selectedCategory != null;
    final List<String> availableTitles = JobSuggestions.titlesForCategory(
      _selectedCategory,
    );

    return Column(
      children: [
        Center(
          child: Stack(
            alignment: .bottomRight,
            children: [
              //
              Container(
                decoration: BoxDecoration(
                  shape: .circle,
                  border: .all(color: AppColors.primaryColor, width: 1.5),
                ),
                child: CircleAvatar(
                  radius: 60.r,
                  backgroundColor: Colors.grey.shade100,
                  backgroundImage: widget.backgroundImage,
                  child: widget.backgroundImage == null
                      ? Icon(
                          CupertinoIcons.person,
                          size: 70.sp,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
              ),
              //
              GestureDetector(
                onTap: widget.onTapPickAvatar,
                child: CircleAvatar(
                  radius: 18.r,
                  backgroundColor: AppColors.primaryColor,
                  child: SvgPicture.asset(
                    widget.backgroundImage == null
                        ? "assets/svgs/camera.svg"
                        : "assets/svgs/pen_edit.svg",
                    colorFilter: const .mode(Colors.white, .srcIn),
                  ),
                ),
              ),
              //
            ],
          ),
        ),
        //
        verticalSpace(25),
        // Name
        TextFormField(
          controller: widget.nameController,
          decoration: const InputDecoration(
            labelText: "Full Name",
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: (val) {
            final v = val?.trim() ?? "";
            if (v.isEmpty) return "Please enter your name";
            if (v.length < 2) {
              return "Name must be at least 2 characters";
            }

            if (RegExp(r'[0-9]').hasMatch(v)) {
              return "Name cannot contain numbers";
            }

            if (!RegExp(r'^[a-zA-Z\u0600-\u06FF\s]+$').hasMatch(v)) {
              return "Name can only contain letters";
            }
            return null;
          },
        ),
        //
        verticalSpace(15),
        //
        AutocompleteTextField(
          controller: widget.jobCategoryController,
          labelText: "Job Category (e.g. Software Engineering)",
          prefixIcon: Icons.category_outlined,
          suggestions: JobSuggestions.categories,
          onSelected: (_) => _syncCategoryFromController(
            clearInvalidTitle: true,
            notify: true,
          ),
          onChanged: (_) => _syncCategoryFromController(
            clearInvalidTitle: true,
            notify: true,
          ),
          validator: (val) {
            final text = val?.trim() ?? "";
            if (text.isEmpty) return "Required";
            if (!JobSuggestions.categories.contains(text)) {
              return "Please select a valid category from the suggestions";
            }
            return null;
          },
        ),
        //
        verticalSpace(15),
        //
        AutocompleteTextField(
          key: ValueKey(_selectedCategory ?? "no_category"),
          controller: widget.jobTitleController,
          enabled: hasValidCategory,
          labelText: hasValidCategory
              ? "Job Title (e.g. Flutter Developer)"
              : "Select a Job Category first",
          hintText: hasValidCategory ? null : "Select a Job Category first",
          prefixIcon: Icons.work_outline,
          suggestions: availableTitles,
          validator: (val) {
            if (!hasValidCategory) return "Select a Job Category first";
            final text = val?.trim() ?? "";
            if (text.isEmpty) return "Required";
            if (!availableTitles.contains(text)) {
              return "Please select a valid job title for this category";
            }
            return null;
          },
        ),
        //
      ],
    );
    //
  }
}
