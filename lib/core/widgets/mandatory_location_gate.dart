import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';

/// Full-screen, non-dismissible location gate for Job Seekers.
///
/// Blocks access to [child] whenever device Location Services (GPS) are OFF
/// or Location Permission is denied / denied forever. Automatically re-checks
/// when returning from Android/iOS Settings or when GPS service status changes.
class MandatoryLocationGate extends StatefulWidget {
  final Widget child;
  final VoidCallback? onLocationReady;

  const MandatoryLocationGate({
    super.key,
    required this.child,
    this.onLocationReady,
  });

  @override
  State<MandatoryLocationGate> createState() => _MandatoryLocationGateState();
}

class _MandatoryLocationGateState extends State<MandatoryLocationGate>
    with WidgetsBindingObserver {
  bool _isChecking = true;
  bool _isLocationReady = false;
  bool _serviceEnabled = false;
  LocationPermission _permission = .denied;
  bool _isHandlingAction = false;
  StreamSubscription<ServiceStatus>? _serviceStatusSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenToServiceStatus();
    _verifyLocationStatus(requestIfDenied: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _serviceStatusSub?.cancel();
    super.dispose();
  }

  void _listenToServiceStatus() {
    try {
      _serviceStatusSub = Geolocator.getServiceStatusStream().listen((_) {
        _verifyLocationStatus();
      });
    } catch (_) {
      // Service status stream may not be supported on all platforms
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == .resumed) {
      _verifyLocationStatus();
    }
  }

  Future<void> _verifyLocationStatus({bool requestIfDenied = false}) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    var permission = await Geolocator.checkPermission();

    if (serviceEnabled && requestIfDenied && permission == .denied) {
      permission = await Geolocator.requestPermission();
    }

    final ready =
        serviceEnabled && (permission == .whileInUse || permission == .always);

    final wasReady = _isLocationReady;

    if (!mounted) return;
    setState(() {
      _isChecking = false;
      _serviceEnabled = serviceEnabled;
      _permission = permission;
      _isLocationReady = ready;
    });

    if (ready && !wasReady) {
      widget.onLocationReady?.call();
    }
  }

  Future<void> _handleActionTap() async {
    if (_isHandlingAction) return;
    _isHandlingAction = true;

    try {
      if (!_serviceEnabled) {
        await Geolocator.openLocationSettings();
      } else if (_permission == .denied) {
        await Geolocator.requestPermission();
        await _verifyLocationStatus();
      } else if (_permission == .deniedForever) {
        await Geolocator.openAppSettings();
      } else {
        await _verifyLocationStatus();
      }
    } finally {
      _isHandlingAction = false;
    }
  }

  String get _buttonLabel {
    if (!_serviceEnabled) return "Turn On Location";
    if (_permission == .deniedForever) {
      return "Open App Settings";
    }
    return "Allow Location Access";
  }

  String get _statusHint {
    if (!_serviceEnabled) {
      return "Your device GPS is Turned Off, Tap Anywhere To Open Location Settings";
    }
    if (_permission == .deniedForever) {
      return "Location permission is Permanently Denied, Tap Anywhere To Enable it in App Settings";
    }
    return "Tap Anywhere To Grant Location Permission and Continue";
  }

  @override
  Widget build(BuildContext context) {
    if (_isLocationReady) {
      return widget.child;
    }

    if (_isChecking) {
      return const Scaffold(
        backgroundColor: AppColors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryColor),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: GestureDetector(
          behavior: .opaque,
          onTap: _handleActionTap,
          child: SafeArea(
            child: Padding(
              padding: .symmetric(horizontal: 28.w),
              child: Column(
                mainAxisAlignment: .center,
                children: [
                  SvgPicture.asset("assets/svgs/joby_logo.svg"),
                  verticalSpace(28),
                  Text(
                    "Location Access Required",
                    textAlign: .center,
                    style: TextStyle(
                      fontFamily: "BrunoAceSC",
                      fontSize: 20.sp,
                      fontWeight: .bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  verticalSpace(14),
                  Text(
                    "JOBY Requires Your Location To Match Your Profile With Nearby Companies and Local Opportunities",
                    textAlign: .center,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  verticalSpace(12),
                  Text(
                    _statusHint,
                    textAlign: .center,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: .w600,
                      color: AppColors.primaryColor,
                      height: 1.4,
                    ),
                  ),
                  verticalSpace(32),
                  SizedBox(
                    width: .infinity,
                    height: 52.h,
                    child: ElevatedButton.icon(
                      onPressed: _handleActionTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: .circular(16.r),
                        ),
                      ),
                      label: Text(
                        _buttonLabel,
                        style: TextStyle(fontSize: 15.sp, fontWeight: .bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
