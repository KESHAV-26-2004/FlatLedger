import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/villa_model.dart';



class VillaService {


  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;



  Future<VillaModel?> getVillaById(
      String villaId,
      ) async {


    final snapshot =
    await _firestore
        .collection(
        FirestoreCollections.villas
    )
        .doc(villaId)
        .get();



    if(!snapshot.exists){

      return null;

    }



    return VillaModel.fromMap(
      snapshot.data()!,
      snapshot.id,
    );

  }

  Future<String> createVilla(
      VillaModel villa,
      ) async {


    final doc =
    await _firestore
        .collection(
      FirestoreCollections.villas,
    )
        .add(
      villa.toMap(),
    );


    return doc.id;

  }
}