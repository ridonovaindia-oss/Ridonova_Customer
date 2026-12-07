import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/app_update_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final notificationService = NotificationService();
    await notificationService.initialize();
  } catch (e) {
    debugPrint('Notification Service initialization warning : $e');
  }

  runApp(const ProviderScope(child: RidonovaApp()));
}

class RidonovaApp extends StatefulWidget {
  const RidonovaApp({super.key});

  @override
  State<RidonovaApp> createState() => _RidonovaAppState();
}

class _RidonovaAppState extends State<RidonovaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppUpdateService.instance.checkForUpdate();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppUpdateService.instance.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppUpdateService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: MaterialApp(
        title: 'Ridonova - Customer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}


// #	Status Name (API / DB)	Driver Side Action / Meaning	Customer Mobile App UI
// 1	searching (ya pending)	Customer ne ride request ki hai. Nearby drivers ko popup request ja rahi hai.	Radar animation / "Looking for nearby drivers..."
// 2	accepted	Driver ne ride accept kar li hai aur pickup ki taraf nikal gaya hai.	Captain details (Name, Car, Rating) + 4-digit START OTP PIN display hota hai.
// 3	arrived (ya driver_arrived)	Driver pickup location par pahunch gaya hai aur usne "I HAVE ARRIVED" dabaya.	"Driver arrived at pickup location. Share OTP with driver."
// 4	in_progress (ya started)	Driver ne customer se 4-digit OTP le kar Verify & Start kar diya.	Live tracking start: "Heading to destination • Trip Active" (Aapke screenshot wali screen)
// 5	completed	Driver dropoff par pahunch kar "COMPLETE RIDE" dabata hai.	Screen update hokar "Trip Completed! 🎉" popup/receipt modal khulta hai aur rating aati hai.
// 6	cancelled	Rider ya Driver kisi wajah se ride cancel karta hai.	"Ride Cancelled" notification aati hai aur home map par reset ho jata hai.
