import 'package:go_router/go_router.dart';
import 'package:lc_corp_assign/features/medicine/presentation/screens/home_screen.dart';
import 'package:lc_corp_assign/features/medicine/presentation/screens/add_medicine_screen.dart';
import 'package:lc_corp_assign/features/medicine/presentation/screens/medicine_detail_screen.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';
import 'package:lc_corp_assign/features/splash/presentation/screens/splash_screen.dart';

final goRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/add',
      builder: (context, state) {
        final medicine = state.extra as Medicine?;
        return AddMedicineScreen(medicine: medicine);
      },
    ),
    GoRoute(
      path: '/medicine-detail',
      builder: (context, state) {
        final medicine = state.extra as Medicine;
        return MedicineDetailScreen(medicine: medicine);
      },
    ),
  ],
);
