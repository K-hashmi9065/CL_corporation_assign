import 'package:fpdart/fpdart.dart';
import 'package:lc_corp_assign/core/errors/failure.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';

abstract class MedicineRepository {
  Future<List<Medicine>> getMedicines();
  Future<Either<Failure, Unit>> addMedicine(Medicine medicine);
  Future<Either<Failure, Unit>> editMedicine(Medicine medicine);
  Future<Either<Failure, Unit>> deleteMedicine(String id);
}
