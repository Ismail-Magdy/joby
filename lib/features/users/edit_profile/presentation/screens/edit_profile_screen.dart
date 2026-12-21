import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:ionicons/ionicons.dart';
import 'package:joby/core/helpers/extensions.dart';
import 'package:joby/core/helpers/job_suggestions.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/custom_feedback_dialog.dart';
import 'package:joby/features/users/edit_profile/manager/edit_profile_cubit.dart';
import 'package:joby/features/users/edit_profile/manager/edit_profile_state.dart';
import 'package:joby/features/users/edit_profile/presentation/components/edit_profile_text_field.dart';
import 'package:joby/features/users/edit_profile/presentation/widgets/custom_avatar_widget.dart';
import 'package:joby/features/users/edit_profile/presentation/widgets/custom_edit_profile_bold_text.dart';
import 'package:joby/features/users/edit_profile/presentation/widgets/custom_save_button.dart';
import 'package:joby/features/users/edit_profile/presentation/components/edit_profile_cv_upload.dart';
import 'package:joby/features/users/edit_profile/presentation/components/edit_profile_drop_down.dart';
import 'package:joby/features/users/edit_profile/presentation/components/edit_profile_intl_phone.dart';
import 'package:joby/features/users/edit_profile/presentation/widgets/show_valid_message.dart';
import 'package:joby/features/users/user_info/data/models/user_info_model.dart';

class EditProfileScreen extends StatefulWidget {
  final UserInfoModel? currentUserInfo;

  const EditProfileScreen({super.key, this.currentUserInfo});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Personal info controllers
  final _nameController = TextEditingController();

  // Social link controllers
  final _linkedinController = TextEditingController();
  final _githubController = TextEditingController();
  final _behanceController = TextEditingController();

  String _completeWhatsappNumber = "";
  bool _isPhoneValid = true;
  bool _isPhoneEmpty = false;
  Country? _selectedCountry;

  // Dropdown selections
  String? _selectedJobCategory;
  String? _selectedJobTitle;
  String? _selectedLevel;
  String? _selectedWorkType;

  // Avatar
  File? _pickedAvatarFile;

  // CV
  String? _pickedCvName;

  // Track initial values for change detection
  late final String _initialName;
  late final String? _initialJobCategory;
  late final String? _initialJobTitle;
  late final String _initialWhatsapp;
  late final String _initialLinkedin;
  late final String _initialGithub;
  late final String _initialBehance;
  late final String? _initialLevel;
  late final String? _initialWorkType;

  // Dropdown options (same as user_info_screen.dart)
  static const List<String> _levelOptions = [
    "Junior",
    "Mid Level",
    "Senior",
    "Lead",
  ];
  //
  static const List<String> _workTypeOptions = ["Remote", "On Site", "Hybrid"];

  @override
  void initState() {
    super.initState();
    _prefillFields();
  }

  String _getInitialWhatsapp(String? dbWhatsapp) {
    if (dbWhatsapp == null || dbWhatsapp.isEmpty) return "";
    if (dbWhatsapp.startsWith("+")) return dbWhatsapp;
    if (dbWhatsapp.startsWith("01") && dbWhatsapp.length == 11) {
      return "+20${dbWhatsapp.substring(1)}";
    }
    if (dbWhatsapp.startsWith("20")) {
      return "+$dbWhatsapp";
    }
    return "+20$dbWhatsapp";
  }

  /// Pre-fill all controllers & dropdowns with existing user data
  void _prefillFields() {
    final user = widget.currentUserInfo;
    if (user != null) {
      _nameController.text = user.name;

      // Gracefully validate legacy category and title against JobSuggestions
      if (JobSuggestions.categories.contains(user.jobCategory)) {
        _selectedJobCategory = user.jobCategory;
        final validTitles = JobSuggestions.titlesForCategory(
          _selectedJobCategory,
        );
        if (validTitles.contains(user.jobTitle)) {
          _selectedJobTitle = user.jobTitle;
        }
      }

      _completeWhatsappNumber = _getInitialWhatsapp(user.whatsapp);
      _isPhoneEmpty = user.whatsapp.isEmpty;

      _linkedinController.text = user.linkedin ?? "";
      _githubController.text = user.github ?? "";
      _behanceController.text = user.behance ?? "";

      // Only set dropdown if value is valid
      if (_levelOptions.contains(user.level)) {
        _selectedLevel = user.level;
      }
      if (_workTypeOptions.contains(user.typeOfWork)) {
        _selectedWorkType = user.typeOfWork;
      }
    }

    // Store initial values for change detection
    _initialName = _nameController.text;
    _initialJobCategory = _selectedJobCategory;
    _initialJobTitle = _selectedJobTitle;
    _initialWhatsapp = _completeWhatsappNumber;
    _initialLinkedin = _linkedinController.text;
    _initialGithub = _githubController.text;
    _initialBehance = _behanceController.text;
    _initialLevel = _selectedLevel;
    _initialWorkType = _selectedWorkType;
  }

  /// Check if any field has been modified from its initial value
  bool get _hasUnsavedChanges {
    return _nameController.text != _initialName ||
        _selectedJobCategory != _initialJobCategory ||
        _selectedJobTitle != _initialJobTitle ||
        _completeWhatsappNumber != _initialWhatsapp ||
        _linkedinController.text != _initialLinkedin ||
        _githubController.text != _initialGithub ||
        _behanceController.text != _initialBehance ||
        _selectedLevel != _initialLevel ||
        _selectedWorkType != _initialWorkType ||
        _pickedAvatarFile != null ||
        _pickedCvName != null;
  }

  /// Show a confirmation dialog when the user tries to leave with unsaved changes
  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: .circular(20.r)),
        //
        title: Text(
          "Unsaved Changes",
          style: TextStyle(
            fontFamily: "BrunoAceSC",
            fontSize: 18.sp,
            fontWeight: .bold,
          ),
        ),
        //
        content: Text(
          "You Have unsaved Changes. What Would You Like to Do?",
          style: TextStyle(
            fontSize: 14.sp,
            color: Colors.grey.shade700,
            height: 1.5,
          ),
        ),
        //
        actions: [
          // Discard Button
          TextButton(
            onPressed: () => Navigator.pop(context, "discard"),
            child: Text(
              "Discard",
              style: TextStyle(
                color: Colors.red.shade400,
                fontSize: 14.sp,
                fontWeight: .w600,
              ),
            ),
          ),
          //
          // Save Button
          ElevatedButton(
            onPressed: () => Navigator.pop(context, "save"),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(borderRadius: .circular(12.r)),
              elevation: 0,
              padding: .symmetric(horizontal: 20.w, vertical: 10.h),
            ),
            child: Text(
              "Save Changes",
              style: TextStyle(
                color: Colors.white,
                fontSize: 14.sp,
                fontWeight: .w600,
              ),
            ),
          ),
          //
        ],
      ),
    );

    if (result == "save") {
      if (_formKey.currentState!.validate() && _isPhoneValid) {
        _triggerSave();
        return false;
      } else {
        if (!mounted) return false;
        CustomFeedbackDialog.showWarning(
          context,
          title: "Required Fields",
          message: "Fill Required Fields Properly",
        );
        return false;
      }
    }

    return result == "discard";
  }

  /// Trigger the save via cubit
  void _triggerSave() {
    if (!_formKey.currentState!.validate() || !_isPhoneValid) {
      CustomFeedbackDialog.showWarning(
        context,
        title: "Required Fields",
        message: "Fill Required Fields Properly",
      );
      return;
    }
    context.read<EditProfileCubit>().saveChanges(
      name: _nameController.text,
      jobCategory: _selectedJobCategory ?? "",
      jobTitle: _selectedJobTitle ?? "",
      level: _selectedLevel ?? "",
      typeOfWork: _selectedWorkType ?? "",
      whatsapp: _completeWhatsappNumber,
      linkedin: _linkedinController.text,
      github: _githubController.text,
      behance: _behanceController.text,
      previousAvatarUrl: widget.currentUserInfo?.avatarUrl,
      previousCvUrl: widget.currentUserInfo?.cvUrl,
    );
  }

  /// Dispose Controllers
  @override
  void dispose() {
    _nameController.dispose();
    _linkedinController.dispose();
    _githubController.dispose();
    _behanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      //
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          context.pop();
        }
      },
      //
      child: Scaffold(
        backgroundColor: Colors.white,
        // App Bar
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Text(
            "Edit Profile",
            style: TextStyle(
              color: Colors.black87,
              fontSize: 20.sp,
              fontWeight: .bold,
              fontFamily: "BrunoAceSC",
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
            onPressed: () async {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) {
                context.pop();
              }
            },
          ),
        ),
        //
        body: BlocConsumer<EditProfileCubit, EditProfileState>(
          //
          listener: (context, state) {
            //
            if (state is EditProfileAvatarPicked) {
              setState(() {
                _pickedAvatarFile = state.file;
              });
            }
            //
            else if (state is EditProfileCvPicked) {
              setState(() {
                _pickedCvName = state.fileName;
              });
            }
            //
            // Success
            else if (state is EditProfileSuccess) {
              CustomFeedbackDialog.showSuccess(
                context,
                title: "Success",
                message: "Profile Updated Successfully",
                onFinish: () {
                  if (mounted) {
                    Navigator.pop(context, true);
                  }
                },
              );
            }
            // Error
            else if (state is EditProfileError) {
              CustomFeedbackDialog.showError(
                context,
                title: "Update Failed",
                message: state.message,
              );
            }
          },
          //
          builder: (context, state) {
            final cubit = context.read<EditProfileCubit>();
            final isLoading = state is EditProfileLoading;

            return Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: .symmetric(horizontal: 24.w, vertical: 20.h),
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    // Avatar
                    CustomAvatarWidget(
                      backgroundImage: _buildAvatarImage(),

                      onTap: isLoading ? null : () => cubit.pickAvatar(),
                      icon: _shouldShowAvatarPlaceholder()
                          ? "assets/svgs/camera.svg"
                          : "assets/svgs/pen_edit.svg",
                      child: _shouldShowAvatarPlaceholder()
                          ? Icon(
                              Ionicons.person,
                              size: 50.sp,
                              color: Colors.grey.shade400,
                            )
                          : null,
                    ),
                    //
                    verticalSpace(40),
                    //
                    //  Personal Info Section
                    CustomEditProfileBoldText(text: "Personal Info"),
                    //
                    verticalSpace(20),
                    //
                    // Name
                    EditProfileTextField(
                      controller: _nameController,
                      label: "Full Name",
                      hint: "eg. Ahmed Mohamed",
                      icon: Ionicons.personOutline,
                      iconColor: AppColors.primaryColor,
                      autovalidateMode: .onUserInteraction,
                      validator: (val) {
                        final v = val?.trim() ?? "";
                        if (v.isEmpty) return "Please Enter Your Name";
                        if (v.length < 2) {
                          return "Name Must be at Least 2 Characters";
                        }
                        if (RegExp(r'[0-9]').hasMatch(v)) {
                          return "Name Cannot Contain Numbers";
                        }
                        if (!RegExp(
                          r'^[a-zA-Z\u0600-\u06FF\s]+$',
                        ).hasMatch(v)) {
                          return "Name Can Only Contain Letters";
                        }
                        return null;
                      },
                    ),
                    //
                    verticalSpace(15),
                    //
                    // Job Category Dropdown
                    _buildSectionLabel("Job Category"),
                    //
                    verticalSpace(8),
                    //
                    EditProfileDropDown(
                      value: _selectedJobCategory,
                      hint: "Select Your Job Category",
                      icon: Icons.category_outlined,
                      items: JobSuggestions.categories,
                      validator: (val) => (val == null || val.isEmpty)
                          ? "Please Select a Job Category"
                          : null,
                      onChanged: (val) {
                        setState(() {
                          _selectedJobCategory = val;
                          final validTitles = JobSuggestions.titlesForCategory(
                            val,
                          );
                          if (!validTitles.contains(_selectedJobTitle)) {
                            _selectedJobTitle = null;
                          }
                        });
                      },
                    ),
                    //
                    verticalSpace(15),
                    //
                    // Job Title Dropdown (cascading from Job Category)
                    _buildSectionLabel("Job Title"),
                    //
                    verticalSpace(8),
                    //
                    EditProfileDropDown(
                      key: ValueKey(
                        "job_title_${_selectedJobCategory ?? 'none'}",
                      ),
                      value: _selectedJobTitle,
                      hint: _selectedJobCategory == null
                          ? "Select a Job Category first"
                          : "Select Your Job Title",
                      icon: Ionicons.briefcaseOutline,
                      items: JobSuggestions.titlesForCategory(
                        _selectedJobCategory,
                      ),
                      validator: (val) {
                        if (_selectedJobCategory == null) {
                          return "Select a Job Category first";
                        }
                        if (val == null || val.isEmpty) {
                          return "Please Select a Job Title";
                        }
                        return null;
                      },
                      onChanged: _selectedJobCategory == null
                          ? null
                          : (val) => setState(() => _selectedJobTitle = val),
                    ),
                    //
                    verticalSpace(15),
                    //
                    // Level Dropdown
                    _buildSectionLabel("Level"),
                    //
                    verticalSpace(8),
                    //
                    EditProfileDropDown(
                      value: _selectedLevel,
                      hint: "Select Your Level",
                      icon: Ionicons.statsChartOutline,
                      items: _levelOptions,
                      onChanged: (val) => setState(() => _selectedLevel = val),
                    ),
                    //
                    verticalSpace(15),
                    //
                    // Work Type Dropdown
                    _buildSectionLabel("Type of Work"),
                    //
                    verticalSpace(8),
                    //
                    EditProfileDropDown(
                      value: _selectedWorkType,
                      hint: "Select Work Type",
                      icon: Ionicons.locationOutline,
                      items: _workTypeOptions,
                      onChanged: (val) =>
                          setState(() => _selectedWorkType = val),
                    ),
                    //
                    verticalSpace(30),
                    //
                    //  Social Links Section
                    CustomEditProfileBoldText(text: "Social Links"),
                    //
                    verticalSpace(20),
                    //
                    EditProfileIntlPhone(
                      initialValue: _initialWhatsapp.isNotEmpty
                          ? _initialWhatsapp
                          : null,
                      initialCountryCode: _initialWhatsapp.isEmpty
                          ? "EG"
                          : null,
                      isPhoneValid: _isPhoneValid,
                      onChangedPhone: (phone) {
                        setState(() {
                          _isPhoneEmpty = phone.number.isEmpty;
                          _completeWhatsappNumber = phone.completeNumber;

                          if (_selectedCountry != null) {
                            _isPhoneValid =
                                phone.number.length >=
                                    _selectedCountry!.minLength &&
                                phone.number.length <=
                                    _selectedCountry!.maxLength;
                          } else {
                            try {
                              _selectedCountry = countries.firstWhere(
                                (c) => c.code == phone.countryISOCode,
                              );
                              _isPhoneValid =
                                  phone.number.length >=
                                      _selectedCountry!.minLength &&
                                  phone.number.length <=
                                      _selectedCountry!.maxLength;
                            } catch (_) {
                              _isPhoneValid = false;
                            }
                          }
                        });
                      },
                      onChangedCountry: (country) {
                        setState(() {
                          _selectedCountry = country;
                        });
                      },
                    ),
                    //
                    // Show validation message if phone is invalid and not empty
                    if (_isPhoneValid && !_isPhoneEmpty)
                      // Show valid message
                      ShowValidMessage(),
                    //
                    verticalSpace(15),
                    //
                    EditProfileTextField(
                      controller: _linkedinController,
                      label: "LinkedIn URL",
                      hint: "https://linkedin.com/in/username",
                      icon: Ionicons.logoLinkedin,
                      iconColor: const Color(0xff0077B5),
                    ),
                    //
                    verticalSpace(15),
                    //
                    EditProfileTextField(
                      controller: _githubController,
                      label: "GitHub URL",
                      hint: "https://github.com/username",
                      icon: Ionicons.logoGithub,
                      iconColor: const Color(0xff333333),
                    ),
                    //
                    verticalSpace(15),
                    //
                    EditProfileTextField(
                      controller: _behanceController,
                      label: "Behance URL",
                      hint: "https://behance.net/username",
                      icon: Ionicons.logoBehance,
                      iconColor: const Color(0xff1769FF),
                    ),
                    //
                    verticalSpace(30),
                    //
                    //  CV Section
                    CustomEditProfileBoldText(text: "CV"),
                    //
                    verticalSpace(15),
                    //
                    // CV Upload
                    EditProfileCvUpload(
                      onTap: isLoading ? null : () => cubit.pickCv(),
                      pickedCvName: _pickedCvName,
                    ),
                    //
                    verticalSpace(50),
                    //
                    //  Save Button
                    CustomSaveButton(
                      onPressed: isLoading ? null : _triggerSave,
                      isLoading: isLoading,
                    ),
                    //
                    verticalSpace(30),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Returns the appropriate avatar image provider.
  ImageProvider? _buildAvatarImage() {
    // Priority: picked file → existing network URL → null
    if (_pickedAvatarFile != null) {
      return FileImage(_pickedAvatarFile!);
    }
    final url = widget.currentUserInfo?.avatarUrl;
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImageProvider(url);
    }
    return null;
  }

  /// Whether to show the fallback person icon in the avatar.
  bool _shouldShowAvatarPlaceholder() {
    if (_pickedAvatarFile != null) return false;
    final url = widget.currentUserInfo?.avatarUrl;
    return url == null || url.isEmpty;
  }

  /// Builds a styled section label for dropdown fields.
  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: .w600,
        color: Colors.grey.shade700,
      ),
    );
  }
}
