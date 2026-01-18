class EmployeePermissions {
  final String? id;
  final int employeeId;
  final Map<String, bool> flags;
  final int? grantedBy;
  final DateTime? grantedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const _reserved = {
    'id',
    'employee_id',
    'granted_by',
    'granted_at',
    'created_at',
    'updated_at',
  };

  const EmployeePermissions({
    this.id,
    required this.employeeId,
    this.flags = const {},
    this.grantedBy,
    this.grantedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory EmployeePermissions.fromMap(Map<String, dynamic> map) {
    final flags = <String, bool>{};
    map.forEach((key, value) {
      if (!_reserved.contains(key) && value is bool) {
        flags[key] = value;
      }
    });
    return EmployeePermissions(
      id: map['id'] as String?,
      employeeId: (map['employee_id'] as num).toInt(),
      flags: flags,
      grantedBy: (map['granted_by'] as num?)?.toInt(),
      grantedAt: map['granted_at'] != null
          ? DateTime.tryParse(map['granted_at'])
          : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'])
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      if (id != null) 'id': id,
      'employee_id': employeeId,
      if (grantedBy != null) 'granted_by': grantedBy,
      if (grantedAt != null) 'granted_at': grantedAt!.toIso8601String(),
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
    map.addAll(flags);
    return map;
  }

  bool has(String key) => flags[key] == true;

  EmployeePermissions copyWith({Map<String, bool>? flags}) {
    return EmployeePermissions(
      id: id,
      employeeId: employeeId,
      flags: flags ?? this.flags,
      grantedBy: grantedBy,
      grantedAt: grantedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
