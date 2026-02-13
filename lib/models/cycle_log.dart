import 'package:hive/hive.dart';

part 'cycle_log.g.dart';

@HiveType(typeId: 1)
class CycleLog extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late DateTime startDate;

  @HiveField(2)
  late DateTime endDate;

  @HiveField(3)
  late FlowIntensity flowIntensity;

  CycleLog({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.flowIntensity,
  });
}

@HiveType(typeId: 6)
enum FlowIntensity {
  @HiveField(0)
  spotting,

  @HiveField(1)
  light,

  @HiveField(2)
  medium,

  @HiveField(3)
  heavy,
}
