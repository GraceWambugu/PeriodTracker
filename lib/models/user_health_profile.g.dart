// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_health_profile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserHealthProfileAdapter extends TypeAdapter<UserHealthProfile> {
  @override
  final int typeId = 3;

  @override
  UserHealthProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserHealthProfile(
      id: fields[0] as String,
      cycleLength: fields[1] as int,
      periodLength: fields[2] as int,
      cycleType: fields[3] as CycleType,
      linkedMemberId: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, UserHealthProfile obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.cycleLength)
      ..writeByte(2)
      ..write(obj.periodLength)
      ..writeByte(3)
      ..write(obj.cycleType)
      ..writeByte(4)
      ..write(obj.linkedMemberId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserHealthProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CycleTypeAdapter extends TypeAdapter<CycleType> {
  @override
  final int typeId = 4;

  @override
  CycleType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return CycleType.regular;
      case 1:
        return CycleType.irregular;
      default:
        return CycleType.regular;
    }
  }

  @override
  void write(BinaryWriter writer, CycleType obj) {
    switch (obj) {
      case CycleType.regular:
        writer.writeByte(0);
        break;
      case CycleType.irregular:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CycleTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
