// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_cache_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HomeCacheModelAdapter extends TypeAdapter<HomeCacheModel> {
  @override
  final int typeId = 100;

  @override
  HomeCacheModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HomeCacheModel(
      recentProducts: (fields[0] as List).cast<CachedProduct>(),
      favoriteProducts: (fields[1] as List).cast<CachedProduct>(),
      premiumProducts: (fields[2] as List).cast<CachedProduct>(),
      nearbyProducts: (fields[3] as List).cast<CachedProduct>(),
      lastUpdated: fields[4] as DateTime,
      cacheVersion: fields[5] as String,
      userLatitude: fields[6] as double?,
      userLongitude: fields[7] as double?,
    );
  }

  @override
  void write(BinaryWriter writer, HomeCacheModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.recentProducts)
      ..writeByte(1)
      ..write(obj.favoriteProducts)
      ..writeByte(2)
      ..write(obj.premiumProducts)
      ..writeByte(3)
      ..write(obj.nearbyProducts)
      ..writeByte(4)
      ..write(obj.lastUpdated)
      ..writeByte(5)
      ..write(obj.cacheVersion)
      ..writeByte(6)
      ..write(obj.userLatitude)
      ..writeByte(7)
      ..write(obj.userLongitude);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeCacheModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CacheStatusAdapter extends TypeAdapter<CacheStatus> {
  @override
  final int typeId = 101;

  @override
  CacheStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return CacheStatus.loading;
      case 1:
        return CacheStatus.cached;
      case 2:
        return CacheStatus.expired;
      case 3:
        return CacheStatus.error;
      default:
        return CacheStatus.loading;
    }
  }

  @override
  void write(BinaryWriter writer, CacheStatus obj) {
    switch (obj) {
      case CacheStatus.loading:
        writer.writeByte(0);
        break;
      case CacheStatus.cached:
        writer.writeByte(1);
        break;
      case CacheStatus.expired:
        writer.writeByte(2);
        break;
      case CacheStatus.error:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CacheStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
