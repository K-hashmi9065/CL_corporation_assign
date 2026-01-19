import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lc_corp_assign/core/notifications/notification_service.dart';
import 'package:lc_corp_assign/features/medicine/data/models/medicine_model.dart';
import 'package:lc_corp_assign/features/medicine/presentation/providers/medicine_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // 1. Initialize Hive
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      try {
        Hive.registerAdapter(MedicineModelAdapter());
      } catch (e) {
        // Adapter might be already registered if hot restart
      }
    }

    // 2. Initialize Notification Service

    final notificationService = ref.read(notificationServiceProvider);
    await notificationService.init();

    // 3. Request Permissions
    await _requestPermissions(notificationService);

    // 4. Navigate to Home
    if (mounted) {
      context.go('/');
    }
  }

  Future<void> _requestPermissions(
    NotificationService notificationService,
  ) async {
    // Android 13+ Notification Permission
    PermissionStatus notificationStatus = await Permission.notification.status;

    if (!notificationStatus.isGranted) {
      notificationStatus = await Permission.notification.request();
    }

    // Schedule Exact Alarm Permission (Android 12+)
    PermissionStatus alarmStatus = await Permission.scheduleExactAlarm.status;

    if (!alarmStatus.isGranted) {
      alarmStatus = await Permission.scheduleExactAlarm.request();
    }

    // Also call the notification service's own permission request
    await notificationService.requestPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medical_services_rounded,
              size: 100,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 35),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
