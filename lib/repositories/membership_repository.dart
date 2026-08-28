import '../models/membership_model.dart';
import '../services/membership_service.dart';


class MembershipRepository {


  final MembershipService _service;


  MembershipRepository(
      this._service,
      );



  Future<List<MembershipModel>> getUserMemberships(
      String userId,
      ){

    return _service.getUserMemberships(
      userId,
    );

  }



  Future<void> createMembership(
      MembershipModel membership,
      ){

    return _service.createMembership(
      membership,
    );

  }



  Future<List<MembershipModel>> getVillaMembers(
      String villaId,
      ){

    return _service.getVillaMembers(
      villaId,
    );

  }



  Future<void> removeMember(
      String membershipId,
      ){

    return _service.removeMember(
      membershipId,
    );

  }

  Future<MembershipModel?> getMembership({
    required String villaId,
    required String userId,
  }) {
    return _service.getMembership(
      villaId: villaId,
      userId: userId,
    );
  }

  Stream<List<MembershipModel>> watchUserMemberships(
      String userId,
      ) {

    return _service.watchUserMemberships(
      userId,
    );
  }

  Stream<List<MembershipModel>> watchVillaMembers(
      String villaId,
      ) {

    return _service.watchVillaMembers(
      villaId,
    );
  }

}