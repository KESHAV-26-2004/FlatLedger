import 'personal_ledger_model.dart';
import 'person_balance_summary_model.dart';
import 'person_obligation_model.dart';



class PersonDetailData {


  final String userId;


  final String name;



  final PersonBalanceSummaryModel summary;



  final List<PersonObligationModel> obligations;



  final List<PersonalLedgerItemModel> transactions;



  const PersonDetailData({


    required this.userId,


    required this.name,


    required this.summary,


    required this.obligations,


    required this.transactions,


  });


}