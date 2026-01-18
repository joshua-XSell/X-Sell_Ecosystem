class Employee {
  final int? id;
  final DateTime? createdAt;
  final String? name;
  final String? title;
  final String? profilePic;
  final String? manager;
  final String? mobile;
  final String? email;
  final DateTime? startDate;
  final DateTime? birthDate;
  final String? role;
  final String? userId;
  final int? trainingStep;
  final DateTime? trainingCompletedAt;

  const Employee({
    this.id,
    this.createdAt,
    this.name,
    this.title,
    this.profilePic,
    this.manager,
    this.mobile,
    this.email,
    this.startDate,
    this.birthDate,
    this.role,
    this.userId,
    this.trainingStep,
    this.trainingCompletedAt,
  });

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      id: (map['id'] as num?)?.toInt(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'])
          : null,
      name: map['name'] as String?,
      title: map['title'] as String?,
      profilePic: map['profilePic'] as String?,
      manager: map['manager'] as String?,
      mobile: map['mobile'] as String?,
      email: map['email'] as String?,
      startDate: map['start_date'] != null
          ? DateTime.tryParse(map['start_date'])
          : null,
      birthDate: map['birth_date'] != null
          ? DateTime.tryParse(map['birth_date'])
          : null,
      role: map['role'] as String?,
      userId: map['user_id'] as String?,
      trainingStep: (map['training_step'] as num?)?.toInt(),
      trainingCompletedAt: map['training_completed_at'] != null
          ? DateTime.tryParse(map['training_completed_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_at': createdAt?.toIso8601String(),
      'name': name,
      'title': title,
      'profilePic': profilePic,
      'manager': manager,
      'mobile': mobile,
      'email': email,
      'start_date': startDate?.toIso8601String(),
      'birth_date': birthDate?.toIso8601String(),
      'role': role,
      'user_id': userId,
      'training_step': trainingStep,
      'training_completed_at': trainingCompletedAt?.toIso8601String(),
    }..removeWhere((key, value) => value == null);
  }
}
