class ProductAudience {
  final int productId;
  final String productName;
  final int seenPersons;
  final int clickedPersons;
  final int totalViews;
  final int totalClicks;
  final double clickThroughRate;
  final DateTime? lastViewAt;
  final DateTime? lastClickAt;
  final DateTime createdAt;

  ProductAudience({
    required this.productId,
    required this.productName,
    required this.seenPersons,
    required this.clickedPersons,
    required this.totalViews,
    required this.totalClicks,
    required this.clickThroughRate,
    this.lastViewAt,
    this.lastClickAt,
    required this.createdAt,
  });

  factory ProductAudience.fromJson(Map<String, dynamic> json) {
    return ProductAudience(
      productId: json['product_id'] ?? 0,
      productName: json['product_name'] ?? '',
      seenPersons: json['seen_persons'] ?? 0,
      clickedPersons: json['clicked_persons'] ?? 0,
      totalViews: json['total_views'] ?? 0,
      totalClicks: json['total_clicks'] ?? 0,
      clickThroughRate: (json['click_through_rate'] ?? 0.0).toDouble(),
      lastViewAt: json['last_view_at'] != null 
          ? DateTime.parse(json['last_view_at']) 
          : null,
      lastClickAt: json['last_click_at'] != null 
          ? DateTime.parse(json['last_click_at']) 
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'product_name': productName,
      'seen_persons': seenPersons,
      'clicked_persons': clickedPersons,
      'total_views': totalViews,
      'total_clicks': totalClicks,
      'click_through_rate': clickThroughRate,
      'last_view_at': lastViewAt?.toIso8601String(),
      'last_click_at': lastClickAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'ProductAudience(productId: $productId, productName: $productName, seenPersons: $seenPersons, clickedPersons: $clickedPersons, ctr: $clickThroughRate%)';
  }
}

class ProductAudienceSummary {
  final int totalSeenPersons;
  final int totalClickedPersons;
  final int totalViews;
  final int totalClicks;
  final double averageCtr;

  ProductAudienceSummary({
    required this.totalSeenPersons,
    required this.totalClickedPersons,
    required this.totalViews,
    required this.totalClicks,
    required this.averageCtr,
  });

  factory ProductAudienceSummary.fromJson(Map<String, dynamic> json) {
    return ProductAudienceSummary(
      totalSeenPersons: json['total_seen_persons'] ?? 0,
      totalClickedPersons: json['total_clicked_persons'] ?? 0,
      totalViews: json['total_views'] ?? 0,
      totalClicks: json['total_clicks'] ?? 0,
      averageCtr: (json['average_ctr'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_seen_persons': totalSeenPersons,
      'total_clicked_persons': totalClickedPersons,
      'total_views': totalViews,
      'total_clicks': totalClicks,
      'average_ctr': averageCtr,
    };
  }
}

class ProductAudienceResponse {
  final int userId;
  final int totalProducts;
  final List<ProductAudience> audiences;
  final ProductAudienceSummary summary;

  ProductAudienceResponse({
    required this.userId,
    required this.totalProducts,
    required this.audiences,
    required this.summary,
  });

  factory ProductAudienceResponse.fromJson(Map<String, dynamic> json) {
    return ProductAudienceResponse(
      userId: json['user_id'] ?? 0,
      totalProducts: json['total_products'] ?? 0,
      audiences: (json['audiences'] as List?)
              ?.map((audience) => ProductAudience.fromJson(audience))
              .toList() ??
          [],
      summary: ProductAudienceSummary.fromJson(json['summary'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'total_products': totalProducts,
      'audiences': audiences.map((audience) => audience.toJson()).toList(),
      'summary': summary.toJson(),
    };
  }

  bool get hasAudiences => audiences.isNotEmpty;
  
  @override
  String toString() {
    return 'ProductAudienceResponse(userId: $userId, totalProducts: $totalProducts, audiences: ${audiences.length})';
  }
}

class CreateAudienceRequest {
  final int productId;
  final String action; // 'view' or 'click'
  final int? userId;
  final String? sessionId;
  final String? ipAddress;
  final String? userAgent;

  CreateAudienceRequest({
    required this.productId,
    required this.action,
    this.userId,
    this.sessionId,
    this.ipAddress,
    this.userAgent,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'product_id': productId,
      'action': action,
    };
    
    if (userId != null) data['user_id'] = userId;
    if (sessionId != null) data['session_id'] = sessionId;
    if (ipAddress != null) data['ip_address'] = ipAddress;
    if (userAgent != null) data['user_agent'] = userAgent;
    
    return data;
  }
}

class CreateAudienceResponse {
  final bool success;
  final String message;
  final Map<String, dynamic>? audienceStats;

  CreateAudienceResponse({
    required this.success,
    required this.message,
    this.audienceStats,
  });

  factory CreateAudienceResponse.fromJson(Map<String, dynamic> json) {
    return CreateAudienceResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      audienceStats: json['audience_stats'],
    );
  }
}