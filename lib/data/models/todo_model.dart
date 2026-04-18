// lib/data/models/todo_model.dart

class TodoModel {
  const TodoModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.isDone,
    this.urlCover,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final bool isDone;
  final String? urlCover;
  final String createdAt;
  final String updatedAt;

  factory TodoModel.fromJson(Map<String, dynamic> json) {
    return TodoModel(
      id:          json['id']          as String?  ?? '',
      userId:      json['userId']      as String?  ?? '',
      title:       json['title']       as String?  ?? '',
      description: json['description'] as String?  ?? '',
      isDone:      json['isDone']      as bool?    ?? false,
      urlCover:    json['urlCover']    as String?,
      createdAt:   json['createdAt']   as String?  ?? '',
      updatedAt:   json['updatedAt']   as String?  ?? '',
    );
  }

  TodoModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    bool? isDone,
    String? urlCover,
    String? createdAt,
    String? updatedAt,
  }) {
    return TodoModel(
      id:          id          ?? this.id,
      userId:      userId      ?? this.userId,
      title:       title       ?? this.title,
      description: description ?? this.description,
      isDone:      isDone      ?? this.isDone,
      urlCover:    urlCover    ?? this.urlCover,
      createdAt:   createdAt   ?? this.createdAt,
      updatedAt:   updatedAt   ?? this.updatedAt,
    );
  }
}
