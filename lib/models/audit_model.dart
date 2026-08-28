enum AuditAction {
  create,
  update,
  voided,
  payment,
  settlement,
  reversal,
  invitation,
  permissionDenied,
}

class AuditModel {
  final String id;

  final String villaId;

  final String userId;

  final String entityId;

  final String entityType;

  final AuditAction action;

  final Map<String, dynamic> metadata;

  final DateTime createdAt;

  const AuditModel({
    required this.id,
    required this.villaId,
    required this.userId,
    required this.entityId,
    required this.entityType,
    required this.action,
    this.metadata = const {},
    required this.createdAt,
  });

  factory AuditModel.fromMap(Map<String, dynamic> map, String id) {
    return AuditModel(
      id: id,
      villaId: map['villaId'] ?? '',
      userId: map['userId'] ?? '',
      entityId: map['entityId'] ?? '',
      entityType: map['entityType'] ?? '',
      action: AuditAction.values.firstWhere(
        (action) => action.name == map['action'],
        orElse: () => AuditAction.create,
      ),
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      createdAt:
          map['createdAt'] != null
              ? (map['createdAt'] as dynamic).toDate()
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'villaId': villaId,
      'userId': userId,
      'entityId': entityId,
      'entityType': entityType,
      'action': action.name,
      'metadata': metadata,
      'createdAt': createdAt,
    };
  }
}
