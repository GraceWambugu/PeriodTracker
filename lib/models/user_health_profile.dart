import 'package:hive/hive.dart';

part 'user_health_profile.g.dart';

@HiveType(typeId: 3)
class UserHealthProfile extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late int cycleLength;

  @HiveField(2)
  late int periodLength;

  @HiveField(3)
  late CycleType cycleType;

  @HiveField(4)
  String? linkedMemberId;

  UserHealthProfile({
    required this.id,
    this.cycleLength = 28,
    this.periodLength = 5,
    this.cycleType = CycleType.regular,
    this.linkedMemberId,
  });
}

@HiveType(typeId: 4)
enum CycleType {
  @HiveField(0)
  regular,

  @HiveField(1)
  irregular,
}
