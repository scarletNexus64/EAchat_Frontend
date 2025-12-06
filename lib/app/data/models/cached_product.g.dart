// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cached_product.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CachedProductAdapter extends TypeAdapter<CachedProduct> {
  @override
  final int typeId = 102;

  @override
  CachedProduct read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedProduct(
      id: fields[0] as int,
      name: fields[1] as String,
      price: fields[2] as double,
      description: fields[3] as String?,
      dateId: fields[4] as DateTime,
      active: fields[5] as bool,
      status: fields[6] as String,
      images: (fields[7] as List).cast<CachedProductImage>(),
      user: fields[8] as CachedUser,
      location: fields[9] as CachedLocation,
      createdAt: fields[10] as DateTime,
      updatedAt: fields[11] as DateTime,
      accountType: fields[12] as String,
      distance: fields[13] as double,
      isCertifiedEco: fields[14] as bool,
      isCertifiedVip: fields[15] as bool,
      isCertifiedClassic: fields[16] as bool,
      priceType: fields[17] as String,
      category: fields[18] as CachedCategory,
    );
  }

  @override
  void write(BinaryWriter writer, CachedProduct obj) {
    writer
      ..writeByte(19)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.price)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.dateId)
      ..writeByte(5)
      ..write(obj.active)
      ..writeByte(6)
      ..write(obj.status)
      ..writeByte(7)
      ..write(obj.images)
      ..writeByte(8)
      ..write(obj.user)
      ..writeByte(9)
      ..write(obj.location)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.updatedAt)
      ..writeByte(12)
      ..write(obj.accountType)
      ..writeByte(13)
      ..write(obj.distance)
      ..writeByte(14)
      ..write(obj.isCertifiedEco)
      ..writeByte(15)
      ..write(obj.isCertifiedVip)
      ..writeByte(16)
      ..write(obj.isCertifiedClassic)
      ..writeByte(17)
      ..write(obj.priceType)
      ..writeByte(18)
      ..write(obj.category);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedProductAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CachedProductImageAdapter extends TypeAdapter<CachedProductImage> {
  @override
  final int typeId = 103;

  @override
  CachedProductImage read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedProductImage(
      id: fields[0] as int,
      imageUrl: fields[1] as String,
      uploadedAt: fields[2] as DateTime,
      createdAt: fields[3] as DateTime,
      updatedAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, CachedProductImage obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.imageUrl)
      ..writeByte(2)
      ..write(obj.uploadedAt)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedProductImageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CachedUserAdapter extends TypeAdapter<CachedUser> {
  @override
  final int typeId = 104;

  @override
  CachedUser read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedUser(
      id: fields[0] as String,
      username: fields[1] as String,
      firstname: fields[2] as String,
      lastname: fields[3] as String,
      profile: fields[4] as String?,
      accountType: fields[5] as String,
    );
  }

  @override
  void write(BinaryWriter writer, CachedUser obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.username)
      ..writeByte(2)
      ..write(obj.firstname)
      ..writeByte(3)
      ..write(obj.lastname)
      ..writeByte(4)
      ..write(obj.profile)
      ..writeByte(5)
      ..write(obj.accountType);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedUserAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CachedLocationAdapter extends TypeAdapter<CachedLocation> {
  @override
  final int typeId = 105;

  @override
  CachedLocation read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedLocation(
      id: fields[0] as int,
      name: fields[1] as String,
      latitude: fields[2] as double,
      longitude: fields[3] as double,
    );
  }

  @override
  void write(BinaryWriter writer, CachedLocation obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.latitude)
      ..writeByte(3)
      ..write(obj.longitude);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedLocationAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CachedCategoryAdapter extends TypeAdapter<CachedCategory> {
  @override
  final int typeId = 106;

  @override
  CachedCategory read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedCategory(
      id: fields[0] as int,
      name: fields[1] as String,
      logo: fields[2] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CachedCategory obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.logo);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedCategoryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}