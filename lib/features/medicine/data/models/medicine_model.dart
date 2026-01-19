import 'package:hive/hive.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';

// Manual adapter to avoid build_runner dependency issues
// Manual adapter to avoid build_runner dependency issues
class MedicineModelAdapter extends TypeAdapter<MedicineModel> {
  @override
  final int typeId = 0;

  @override
  MedicineModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    List<DoseSchedule> schedules;

    // Check if we are reading the old format where index 2 was 'dose' (String)
    if (fields[2] is String) {
      // Migration logic for old data
      schedules = [
        DoseSchedule(
          dose: fields[2] as String,
          time: fields[3] as DateTime,
          notificationId: fields[4] as int,
        ),
      ];
    } else {
      // New format: index 2 is a list of maps
      schedules = (fields[2] as List).map((e) {
        final map = Map<String, dynamic>.from(e as Map);
        return DoseSchedule(
          time: map['time'] as DateTime,
          dose: map['dose'] as String,
          notificationId: map['notificationId'] as int,
        );
      }).toList();
    }

    return MedicineModel(
      id: fields[0] as String,
      name: fields[1] as String,
      schedules: schedules,
    );
  }

  @override
  void write(BinaryWriter writer, MedicineModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(
        obj.schedules
            .map(
              (e) => {
                'time': e.time,
                'dose': e.dose,
                'notificationId': e.notificationId,
              },
            )
            .toList(),
      );
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicineModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// Ensure MedicineModel doesn't have partial part file
class MedicineModel extends HiveObject {
  final String id;
  final String name;
  final List<DoseSchedule> schedules;

  MedicineModel({
    required this.id,
    required this.name,
    required this.schedules,
  });

  factory MedicineModel.fromEntity(Medicine medicine) {
    return MedicineModel(
      id: medicine.id,
      name: medicine.name,
      schedules: medicine.schedules,
    );
  }

  Medicine toEntity() {
    return Medicine(id: id, name: name, schedules: schedules);
  }
}
