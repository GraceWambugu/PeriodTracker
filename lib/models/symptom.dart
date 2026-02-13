import 'package:hive/hive.dart';

part 'symptom.g.dart';

@HiveType(typeId: 2)
class Symptom extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late DateTime date;

  @HiveField(3)
  late SymptomIntensity intensity;

  Symptom({
    required this.id,
    required this.name,
    required this.date,
    required this.intensity,
  });
}

@HiveType(typeId: 5)
enum SymptomIntensity {
  @HiveField(0)
  mild,

  @HiveField(1)
  moderate,

  @HiveField(2)
  severe,
}
