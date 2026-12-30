class HomeActivityModel {
  const HomeActivityModel({
    required this.id,
    this.isVip = false,
    required this.title,
    required this.description,
    required this.time,
    this.eventTime,
    required this.location,
    required this.image,
    required this.categoryId,
    this.category = '',
  });
  final String id;
  final bool isVip;
  final String title;
  final String description;
  final String time;
  final DateTime? eventTime;
  final String location;
  final String image;
  final String categoryId;
  final String category;
  factory HomeActivityModel.fromJson(Map<String, dynamic> json) =>
      HomeActivityModel(
        id: json['id'] as String,
        isVip: json['isVip'] as bool? ?? false,
        title: json['title'] as String,
        description: json['description'] as String,
        time: json['time'] as String,
        eventTime: DateTime.tryParse(json['eventTime'] as String? ?? ''),
        location: json['location'] as String,
        image: json['image'] as String,
        categoryId: json['categoryId'] as String,
        category: json['category'] as String? ?? '',
      );
  Map<String, dynamic> toJson() => {
    'id': id,
    'isVip': isVip,
    'title': title,
    'description': description,
    'time': time,
    if (eventTime != null) 'eventTime': eventTime!.toIso8601String(),
    'location': location,
    'image': image,
    'categoryId': categoryId,
    'category': category,
  };
}
