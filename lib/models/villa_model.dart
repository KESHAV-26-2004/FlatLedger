class VillaModel {

  final String id;

  final String name;

  final String address;

  final String ownerId;

  final String? imageUrl;

  final DateTime createdAt;

  final DateTime updatedAt;

  final bool active;


  const VillaModel({

    required this.id,

    required this.name,

    required this.address,

    required this.ownerId,

    this.imageUrl,

    required this.createdAt,

    required this.updatedAt,

    this.active = true,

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


      createdAt:
      map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),


      updatedAt:
      map['updatedAt'] != null
          ? (map['updatedAt'] as dynamic).toDate()
          : DateTime.now(),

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

    );

  }

}