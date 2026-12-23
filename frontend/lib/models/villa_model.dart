import '../core/utils/json_date_utils.dart';

class VillaDeletionRequest {
  final String requestedBy;
  final List<String> approvals;
  final String status;
  final DateTime createdAt;

  const VillaDeletionRequest({
    required this.requestedBy,
    required this.approvals,
    required this.status,
    required this.createdAt,
  });

  factory VillaDeletionRequest.fromMap(Map<String, dynamic> map) {
    final rawApprovals = map['approvals'];
    return VillaDeletionRequest(
      requestedBy: map['requestedBy'] as String? ?? '',
      approvals: rawApprovals is List
          ? rawApprovals.map((e) => e.toString()).toList()
          : const [],
      status: map['status'] as String? ?? 'pending',
      createdAt: parseJsonDate(map['createdAt']),
    );
  }
}

class VillaModel {

  final String id;

  final String name;

  final String address;

  final String ownerId;

  final String? imageUrl;

  final DateTime createdAt;

  final DateTime updatedAt;

  final bool active;

  final VillaDeletionRequest? deletionRequest;


  const VillaModel({

    required this.id,

    required this.name,

    required this.address,

    required this.ownerId,

    this.imageUrl,

    required this.createdAt,

    required this.updatedAt,

    this.active = true,

    this.deletionRequest,

  });



  factory VillaModel.fromMap(
      Map<String, dynamic> map,
      String id,
      ) {

    return VillaModel(

      id: id,

      name: map['name'] ?? '',

      address: map['address'] ?? '',

      ownerId: map['ownerId'] ?? '',

      imageUrl: map['imageUrl'],

      active: map['active'] ?? true,

      deletionRequest: map['deletionRequest'] is Map<String, dynamic>
          ? VillaDeletionRequest.fromMap(
              map['deletionRequest'] as Map<String, dynamic>,
            )
          : null,

      createdAt: parseJsonDate(map['createdAt']),

      updatedAt: parseJsonDate(map['updatedAt']),

    );

  }



  Map<String, dynamic> toMap() {

    return {

      'name': name,

      'address': address,

      'ownerId': ownerId,

      'imageUrl': imageUrl,

      'active': active,

      'createdAt': createdAt,

      'updatedAt': updatedAt,

    };

  }



  VillaModel copyWith({

    String? name,

    String? address,

    String? imageUrl,

    bool? active,

    VillaDeletionRequest? deletionRequest,

    bool clearDeletionRequest = false,

    DateTime? updatedAt,

  }) {

    return VillaModel(

      id: id,

      name: name ?? this.name,

      address: address ?? this.address,

      ownerId: ownerId,

      imageUrl: imageUrl ?? this.imageUrl,

      createdAt: createdAt,

      updatedAt: updatedAt ?? DateTime.now(),

      active: active ?? this.active,

      deletionRequest: clearDeletionRequest
          ? null
          : (deletionRequest ?? this.deletionRequest),

    );

  }

}