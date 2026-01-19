import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';
import 'package:lc_corp_assign/features/medicine/data/repositories/medicine_repository_impl.dart';
import 'package:lc_corp_assign/features/medicine/domain/repositories/medicine_repository.dart';
import 'package:lc_corp_assign/core/notifications/notification_service.dart';
import 'package:uuid/uuid.dart';
import 'dart:math';

// Notification service provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final medicineRepositoryProvider = Provider<MedicineRepository>((ref) {
  return MedicineRepositoryImpl();
});

final medicineControllerProvider =
    StateNotifierProvider<MedicineController, AsyncValue<List<Medicine>>>((
      ref,
    ) {
      return MedicineController(ref);
    });

class MedicineController extends StateNotifier<AsyncValue<List<Medicine>>> {
  final Ref ref;

  MedicineController(this.ref) : super(const AsyncValue.loading()) {
    getMedicines();
  }

  Future<void> getMedicines() async {
    state = const AsyncValue.loading();
    final result = await ref.read(medicineRepositoryProvider).getMedicines();
    state = AsyncValue.data(result);
  }

  Future<void> addMedicine({
    required String name,
    required List<Map<String, dynamic>> schedulesData,
  }) async {
    final repository = ref.read(medicineRepositoryProvider);

    final schedules = schedulesData.map((data) {
      return DoseSchedule(
        time: data['time'] as DateTime,
        dose: data['dose'] as String,
        notificationId: Random().nextInt(100000),
      );
    }).toList();

    final medicine = Medicine(
      id: const Uuid().v4(),
      name: name,
      schedules: schedules,
    );

    // Optimistic update
    final previousState = state.value ?? [];
    state = AsyncValue.data(
      [...previousState, medicine]..sort((a, b) {
        try {
          final aNext = a.getNextSchedule();
          final bNext = b.getNextSchedule();
          int aMinutes = aNext.time.hour * 60 + aNext.time.minute;
          int bMinutes = bNext.time.hour * 60 + bNext.time.minute;
          return aMinutes.compareTo(bMinutes);
        } catch (_) {
          return 0;
        }
      }),
    );

    final result = await repository.addMedicine(medicine);

    result.fold(
      (failure) {
        // Revert on failure
        state = AsyncValue.data(previousState);
        throw failure;
      },
      (_) async {
        // Schedule notification
        final service = ref.read(notificationServiceProvider);
        await service.scheduleNotification(medicine);
      },
    );
  }

  Future<void> deleteMedicine(String id) async {
    final repository = ref.read(medicineRepositoryProvider);

    // Need to find the medicine to cancel notification
    final medicineToDelete = state.value?.firstWhere((m) => m.id == id);
    if (medicineToDelete != null) {
      final service = ref.read(notificationServiceProvider);
      for (var schedule in medicineToDelete.schedules) {
        await service.cancelNotification(schedule.notificationId);
      }
    }

    // Optimistic update
    final previousState = state.value ?? [];
    state = AsyncValue.data(previousState.where((m) => m.id != id).toList());

    final result = await repository.deleteMedicine(id);

    result.fold((failure) {
      state = AsyncValue.data(previousState);
    }, (_) {});
  }

  Future<void> editMedicine(Medicine updatedMedicine) async {
    final repository = ref.read(medicineRepositoryProvider);

    // Get current list
    final previousState = state.value ?? [];

    // Optimistic update
    state = AsyncValue.data(
      previousState
          .map((m) => m.id == updatedMedicine.id ? updatedMedicine : m)
          .toList()
        ..sort((a, b) {
          try {
            final aNext = a.getNextSchedule();
            final bNext = b.getNextSchedule();
            int aMinutes = aNext.time.hour * 60 + aNext.time.minute;
            int bMinutes = bNext.time.hour * 60 + bNext.time.minute;
            return aMinutes.compareTo(bMinutes);
          } catch (_) {
            return 0;
          }
        }),
    );

    // Reschedule notification (cancel old, schedule new)
    // First cancel old ones to be safe (though IDs might be new or same)
    // If IDs are preserved, we just overwrite.
    // If IDs regenerated, we must cancel old ones using the old object.
    // Finding old object:
    final oldMedicine = previousState.firstWhere(
      (m) => m.id == updatedMedicine.id,
      orElse: () => updatedMedicine,
    );
    if (oldMedicine != updatedMedicine) {
      final service = ref.read(notificationServiceProvider);
      for (var s in oldMedicine.schedules) {
        await service.cancelNotification(s.notificationId);
      }
    }

    ref.read(notificationServiceProvider).scheduleNotification(updatedMedicine);

    final result = await repository.editMedicine(updatedMedicine);

    result.fold((failure) {
      // Revert on failure
      state = AsyncValue.data(previousState);
      throw failure;
    }, (_) {});
  }
}
