class CartItem {
  final int id;
  final int userId;
  final int productId;
  final int quantity;
  final ProductDetail productDetail;
  final double? totalPrice;
  final DateTime addedAt;
  final DateTime updatedAt;

  CartItem({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.productDetail,
    this.totalPrice,
    required this.addedAt,
    required this.updatedAt,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      userId: json['user'],
      productId: json['product'],
      quantity: json['quantity'],
      productDetail: ProductDetail.fromJson(json['product_detail']),
      totalPrice: json['total_price'] != null ? double.tryParse(json['total_price'].toString()) : null,
      addedAt: DateTime.parse(json['added_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': userId,
      'product': productId,
      'quantity': quantity,
      'product_detail': productDetail.toJson(),
      'total_price': totalPrice?.toString(),
      'added_at': addedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class ProductDetail {
  final int id;
  final String name;
  final String? price;
  final String priceType;
  final String description;
  final String status;
  final List<String> images;
  final Category category;
  final UserInfo user;
  final LocationInfo? location;

  ProductDetail({
    required this.id,
    required this.name,
    this.price,
    required this.priceType,
    required this.description,
    required this.status,
    required this.images,
    required this.category,
    required this.user,
    this.location,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    return ProductDetail(
      id: json['id'],
      name: json['name'],
      price: json['price'],
      priceType: json['price_type'],
      description: json['description'],
      status: json['status'],
      images: List<String>.from(json['images'] ?? []),
      category: Category.fromJson(json['category']),
      user: UserInfo.fromJson(json['user']),
      location: json['location'] != null ? LocationInfo.fromJson(json['location']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'price_type': priceType,
      'description': description,
      'status': status,
      'images': images,
      'category': category.toJson(),
      'user': user.toJson(),
      'location': location?.toJson(),
    };
  }
}

class Category {
  final int id;
  final String name;
  final ParentCategory? parentCategory;

  Category({
    required this.id,
    required this.name,
    this.parentCategory,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'],
      name: json['name'],
      parentCategory: json['parent_category'] != null 
        ? ParentCategory.fromJson(json['parent_category']) 
        : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parent_category': parentCategory?.toJson(),
    };
  }
}

class ParentCategory {
  final int id;
  final String name;

  ParentCategory({
    required this.id,
    required this.name,
  });

  factory ParentCategory.fromJson(Map<String, dynamic> json) {
    return ParentCategory(
      id: json['id'],
      name: json['name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}

class UserInfo {
  final int id;
  final String username;
  final String firstname;
  final String lastname;

  UserInfo({
    required this.id,
    required this.username,
    required this.firstname,
    required this.lastname,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      id: json['id'],
      username: json['username'],
      firstname: json['firstname'],
      lastname: json['lastname'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'firstname': firstname,
      'lastname': lastname,
    };
  }
}

class LocationInfo {
  final int id;
  final String name;
  final double latitude;
  final double longitude;

  LocationInfo({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  factory LocationInfo.fromJson(Map<String, dynamic> json) {
    return LocationInfo(
      id: json['id'],
      name: json['name'],
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}