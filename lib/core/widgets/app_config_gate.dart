import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/services/app_config_service.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Wraps the app UI and blocks entry when Maintenance Mode or Force Update
/// is active in `public.app_config` (`id = 1`).
class AppConfigGate extends StatefulWidget {
  final AppConfigCheckResult initialResult;
  final Widget child;

  const AppConfigGate({
    super.key,
    required this.initialResult,
    required this.child,
  });

  @override
  State<AppConfigGate> createState() => _AppConfigGateState();
}

class _AppConfigGateState extends State<AppConfigGate> {
  late AppConfigCheckResult _result;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
  }

  Future<void> _retry() async {
    if (_isRetrying) return;
    setState(() => _isRetrying = true);
    final fresh = await AppConfigService.checkAppConfig(
      Supabase.instance.client,
    );
    if (!mounted) return;
    setState(() {
      _result = fresh;
      _isRetrying = false;
    });
  }

  Future<void> _openUpdateUrl() async {
    final raw = _result.updateUrl.trim();
    if (raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_result.isMaintenance) {
      return _GateScaffold(
        icon: Icons.build_rounded,
        title: "Scheduled Maintenance",
        message: _result.maintenanceMessage,
        buttonLabel: _isRetrying ? "Checking" : "Retry",
        onPressed: _isRetrying ? null : _retry,
        isLoading: _isRetrying,
      );
    }

    if (_result.isForceUpdate) {
      return _GateScaffold(
        icon: Icons.system_update_rounded,
        title: "Update Required",
        message: _result.updateMessage,
        buttonLabel: "Update Now",
        onPressed: _openUpdateUrl,
      );
    }

    return widget.child;
  }
}

class _GateScaffold extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _GateScaffold({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: .symmetric(horizontal: 28.w),
            child: Column(
              mainAxisAlignment: .center,
              children: [
                Container(
                  width: 96.w,
                  height: 96.h,
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    shape: .circle,
                  ),
                  child: Icon(icon, size: 46.sp, color: AppColors.primaryColor),
                ),
                verticalSpace(24),
                Text(
                  title,
                  textAlign: .center,
                  style: TextStyle(
                    fontFamily: "BrunoAceSC",
                    fontSize: 20.sp,
                    fontWeight: .bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(12),
                Text(
                  message,
                  textAlign: .center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                verticalSpace(32),
                SizedBox(
                  width: .infinity,
                  height: 50.h,
                  child: ElevatedButton(
                    onPressed: onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: .circular(14.r),
                      ),
                    ),
                    child: isLoading
                        ? SizedBox(
                            width: 20.w,
                            height: 20.w,
                            child: CupertinoActivityIndicator(
                              color: Colors.white,
                              radius: 10.r,
                            ),
                          )
                        : Text(
                            buttonLabel,
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: .bold,
                            ),
                          ),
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
