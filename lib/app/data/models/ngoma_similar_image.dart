
class SimilarImage {
  final int id;
  final String image;
  final String uploadedAt;
  final String createdAt;
  final String updatedAt;
  final String? featureVector;

  SimilarImage({
    required this.id,
    required this.image,
    required this.uploadedAt,
    required this.createdAt,
    required this.updatedAt,
    this.featureVector,
  });

  factory SimilarImage.fromJson(Map<String, dynamic> json) {
    return SimilarImage(
      id: json['id'],
      image: json['image'],
      uploadedAt: json['uploaded_at'],
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
      featureVector: json['feature_vector'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'image': image,
      'uploaded_at': uploadedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'feature_vector': featureVector,
    };
  }
}