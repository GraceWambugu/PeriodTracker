// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'symptom.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SymptomAdapter extends TypeAdapter<Symptom> {
  @override
  final int typeId = 2;

  @override
  Symptom read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Symptom(
      id: fields[0] as String,
      name: fields[1] as String,
      date: fields[2] as DateTime,
      intensity: fields[3] as SymptomIntensity,
    );
  }

  @override
  void write(BinaryWriter writer, Symptom obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(obj.intensity);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SymptomAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SymptomIntensityAdapter extends TypeAdapter<SymptomIntensity> {
  @override
  final int typeId = 5;

  @override
  SymptomIntensity read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return SymptomIntensity.mild;
      case 1:
        return SymptomIntensity.moderate;
      case 2:
        return SymptomIntensity.severe;
      default:
        return SymptomIntensity.mild;
    }
  }

  @override
  void write(BinaryWriter writer, SymptomIntensity obj) {
    switch (obj) {
      case SymptomIntensity.mild:
        writer.writeByte(0);
        break;
      case SymptomIntensity.moderate:
        writer.writeByte(1);
        break;
      case SymptomIntensity.severe:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SymptomIntensityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
