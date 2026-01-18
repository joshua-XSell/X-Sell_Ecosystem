class EmployeeApplication {
  final String id;
  final String userId;
  final String firstName;
  final String lastName;
  final int? age;
  final bool? hasSalesExperience;
  final int? salesExperienceYears;
  final int? phoneContactsCount;
  final bool? currentlyEmployed;
  final String? currentEmployer;
  final String? currentTitle;
  final String? mobile;
  final String? email;
  final String? nationalIdPath;
  final String status;
  final DateTime? createdAt;

  const EmployeeApplication({
    required this.id,
    required this.userId,
    required this.firstName,
    required this.lastName,
    this.age,
    this.hasSalesExperience,
    this.salesExperienceYears,
    this.phoneContactsCount,
    this.currentlyEmployed,
    this.currentEmployer,
    this.currentTitle,
    this.mobile,
    this.email,
    this.nationalIdPath,
    required this.status,
    this.createdAt,
  });

  factory EmployeeApplication.fromMap(Map<String, dynamic> map) {
    return EmployeeApplication(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      firstName: (map['first_name'] ?? '') as String,
      lastName: (map['last_name'] ?? '') as String,
      age: (map['age'] as num?)?.toInt(),
      hasSalesExperience: map['has_sales_experience'] as bool?,
      salesExperienceYears: (map['sales_experience_years'] as num?)?.toInt(),
      phoneContactsCount: (map['phone_contacts_count'] as num?)?.toInt(),
      currentlyEmployed: map['currently_employed'] as bool?,
      currentEmployer: map['current_employer'] as String?,
      currentTitle: map['current_title'] as String?,
      mobile: map['mobile'] as String?,
      email: map['email'] as String?,
      nationalIdPath: map['national_id_path'] as String?,
      status: (map['status'] ?? 'pending') as String,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
