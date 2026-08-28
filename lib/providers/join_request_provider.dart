import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../services/join_request_service.dart';
import '../repositories/join_request_repository.dart';



final joinRequestServiceProvider =
Provider<JoinRequestService>((ref){


  return JoinRequestService();


});




final joinRequestRepositoryProvider =
Provider<JoinRequestRepository>((ref){


  return JoinRequestRepository(

    ref.read(
      joinRequestServiceProvider,
    ),

  );


});