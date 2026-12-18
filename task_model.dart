/// Model data tugas kuliah yang mendukung penyimpanan SQLite dan API JSONPlaceholder.
class TaskModel {
  final int? id;
  final String title;
  final String course;
  final String description;
  final DateTime deadline;
  final String priority;
  final bool isCompleted;
  final String? imagePath;
  final double? latitude;
  final double? longitude;
  final bool isFromApi;
  final String? userEmail;

  const TaskModel({
    this.id,
    required this.title,
    required this.course,
    required this.description,
    required this.deadline,
    required this.priority,
    this.isCompleted = false,
    this.imagePath,
    this.latitude,
    this.longitude,
    this.isFromApi = false,
    this.userEmail,
  });

  /// Membuat [TaskModel] dari respons JSON (mendukung format `/todos` JSONPlaceholder).
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final parsedDeadline = json['deadline'] != null
        ? DateTime.tryParse(json['deadline'].toString())
        : null;

    final completedValue = json['completed'] ?? json['isCompleted'];
    final isDone = completedValue == true || completedValue == 1;

    return TaskModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      title: json['title'] as String? ?? 'Tugas Tanpa Judul',
      course: json['course'] as String? ?? 'Contoh API (JSONPlaceholder)',
      description: json['description'] as String? ??
          'Data contoh tugas kuliah yang diambil dari endpoint /todos JSONPlaceholder.',
      deadline: parsedDeadline ?? DateTime.now().add(const Duration(days: 3)),
      priority: json['priority'] as String? ?? 'Sedang',
      isCompleted: isDone,
      imagePath: json['imagePath'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isFromApi: json['isFromApi'] as bool? ?? !json.containsKey('course'),
      userEmail: json['userEmail'] as String?,
    );
  }

  /// Mengubah [TaskModel] menjadi Map JSON untuk dikirim melalui HTTP POST.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'userId': 1,
      'title': title,
      'completed': isCompleted,
      'course': course,
      'description': description,
      'deadline': deadline.toIso8601String(),
      'priority': priority,
      'imagePath': imagePath,
      'latitude': latitude,
      'longitude': longitude,
      'isFromApi': isFromApi,
      'userEmail': userEmail,
    };
  }

  /// Membuat [TaskModel] dari Map hasil query database SQLite.
  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      course: map['course'] as String? ?? '',
      description: map['description'] as String? ?? '',
      deadline: DateTime.tryParse(map['deadline']?.toString() ?? '') ??
          DateTime.now(),
      priority: map['priority'] as String? ?? 'Sedang',
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      imagePath: map['image_path'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      isFromApi: (map['is_from_api'] as int? ?? 0) == 1,
      userEmail: map['user_email'] as String?,
    );
  }

  /// Mengubah [TaskModel] menjadi Map untuk disimpan ke tabel SQLite.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'course': course,
      'description': description,
      'deadline': deadline.toIso8601String(),
      'priority': priority,
      'is_completed': isCompleted ? 1 : 0,
      'image_path': imagePath,
      'latitude': latitude,
      'longitude': longitude,
      'is_from_api': isFromApi ? 1 : 0,
      'user_email': userEmail,
    };
  }

  /// Membuat salinan [TaskModel] dengan nilai field tertentu yang diperbarui.
  TaskModel copyWith({
    int? id,
    String? title,
    String? course,
    String? description,
    DateTime? deadline,
    String? priority,
    bool? isCompleted,
    String? imagePath,
    double? latitude,
    double? longitude,
    bool? isFromApi,
    String? userEmail,
    bool clearImagePath = false,
    bool clearLocation = false,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      course: course ?? this.course,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      latitude: clearLocation ? null : (latitude ?? this.latitude),
      longitude: clearLocation ? null : (longitude ?? this.longitude),
      isFromApi: isFromApi ?? this.isFromApi,
      userEmail: userEmail ?? this.userEmail,
    );
  }
}
