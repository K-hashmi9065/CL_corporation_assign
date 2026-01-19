import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lc_corp_assign/core/errors/failure.dart';
import 'package:lc_corp_assign/features/medicine/data/models/medicine_model.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';
import 'package:lc_corp_assign/features/medicine/domain/repositories/medicine_repository.dart';

class MedicineRepositoryImpl implements MedicineRepository {
  final String _boxName = 'medicinesBox';

  Future<Box<MedicineModel>> _getBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      return await Hive.openBox<MedicineModel>(_boxName);
    }
    return Hive.box<MedicineModel>(_boxName);
  }

  @override
  Future<Either<Failure, Unit>> addMedicine(Medicine medicine) async {
    try {
      final box = await _getBox();
      final medicineModel = MedicineModel.fromEntity(medicine);
      await box.put(medicine.id, medicineModel);
      return right(unit);
    } catch (e) {
      return left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteMedicine(String id) async {
    try {
      final box = await _getBox();
      await box.delete(id);
      return right(unit);
    } catch (e) {
      return left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<List<Medicine>> getMedicines() async {
    try {
      final box = await _getBox();
      final medicines = box.values.map((e) => e.toEntity()).toList();
      medicines.sort((a, b) {
        try {
          final aNext = a.getNextSchedule();
          final bNext = b.getNextSchedule();
          int aMinutes = aNext.time.hour * 60 + aNext.time.minute;
          int bMinutes = bNext.time.hour * 60 + bNext.time.minute;
          return aMinutes.compareTo(bMinutes);
        } catch (_) {
          return 0; // Handle case where schedules empty
        }
      });
      return medicines;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<Either<Failure, Unit>> editMedicine(Medicine medicine) async {
    try {
      final box = await _getBox();
      final medicineModel = MedicineModel.fromEntity(medicine);
      await box.put(medicine.id, medicineModel);
      return right(unit);
    } catch (e) {
      return left(CacheFailure(e.toString()));
    }
  }
}
