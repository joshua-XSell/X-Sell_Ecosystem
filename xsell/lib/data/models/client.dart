class ClientModel {
  final int id;
  final DateTime? createdAt;
  final String? customerName;
  final String? opportunityName;
  final String? stage;
  final String? projectType;
  final String? contactPerson;
  final String? email;
  final String? mobile;
  final String? customerWebsite;
  final DateTime? dealClosingDate;
  final int? opportunityOwnerId;

  const ClientModel({
    required this.id,
    this.createdAt,
    this.customerName,
    this.opportunityName,
    this.stage,
    this.projectType,
    this.contactPerson,
    this.email,
    this.mobile,
    this.customerWebsite,
    this.dealClosingDate,
    this.opportunityOwnerId,
  });

  factory ClientModel.fromMap(Map<String, dynamic> map) {
    return ClientModel(
      id: (map['id'] as num).toInt(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'])
          : null,
      customerName: map['customer_name'] as String?,
      opportunityName: map['opportunity_name'] as String?,
      stage: map['stage'] as String?,
      projectType: map['project_type'] as String?,
      contactPerson: map['contact_person'] as String?,
      email: map['email'] as String?,
      mobile: map['mobile'] as String?,
      customerWebsite: map['customer_website'] as String?,
      dealClosingDate: map['deal_closing_date'] != null
          ? DateTime.tryParse(map['deal_closing_date'])
          : null,
      opportunityOwnerId: (map['opportunity_owner_id'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'created_at': createdAt?.toIso8601String(),
    'customer_name': customerName,
    'opportunity_name': opportunityName,
    'stage': stage,
    'project_type': projectType,
    'contact_person': contactPerson,
    'email': email,
    'mobile': mobile,
    'customer_website': customerWebsite,
    'deal_closing_date': dealClosingDate?.toIso8601String(),
    'opportunity_owner_id': opportunityOwnerId,
  }..removeWhere((k, v) => v == null);
}
