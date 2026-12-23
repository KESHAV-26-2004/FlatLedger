import '../models/person_balance_summary_model.dart';
import '../models/person_detail_data.dart';
import '../models/person_obligation_model.dart';
import '../services/api_client.dart';
import 'payment_repository.dart';

class PersonalLedgerRepository {
  final ApiClient apiClient;
  final PaymentRepository paymentRepository;

  PersonalLedgerRepository({
    ApiClient? apiClient,
    required this.paymentRepository,
  }) : apiClient = apiClient ?? ApiClient();

  Future<PersonDetailData> getPersonLedger({
    required String villaId,
    required String currentUserId,
    required String otherUserId,
    required String name,
  }) async {
    final res = await apiClient.get(
      '/villas/$villaId/people/$otherUserId/ledger',
      query: const {
        'limit': '4',
        'includeSummary': 'true',
      },
    );

    final ledger = res['ledger'] as Map<String, dynamic>? ?? {};
    final youOwe = (ledger['youOwe'] as num? ?? 0).toDouble();
    final theyOwe = (ledger['theyOwe'] as num? ?? 0).toDouble();
    final netBalance = (ledger['netBalance'] as num? ?? (theyOwe - youOwe)).toDouble();

    final rawObs = ledger['obligations'] as List? ?? [];
    final activeObligations = rawObs.whereType<Map<String, dynamic>>().map((ob) {
      return PersonObligationModel(
        id: ob['id'] as String? ?? '',
        villaId: ob['villaId'] as String? ?? villaId,
        fromUserId: ob['fromUserId'] as String? ?? '',
        toUserId: ob['toUserId'] as String? ?? '',
        amount: (ob['amount'] as num? ?? 0).toDouble(),
        remainingAmount: (ob['remainingAmount'] as num? ?? 0).toDouble(),
      );
    }).toList();

    return PersonDetailData(
      userId: otherUserId,
      name: name,
      summary: PersonBalanceSummaryModel(
        youPaid: 0,
        theyPaid: 0,
        yourShare: 0,
        theirShare: 0,
        youOwe: youOwe,
        theyOwe: theyOwe,
        netBalance: netBalance,
      ),
      obligations: activeObligations,
      transactions: const [],
    );
  }

  Future<PaymentPage> getPersonTransactions({
    required String villaId,
    required String currentUserId,
    required String otherUserId,
    int limit = 4,
    String? lastOutgoingDocument,
    String? lastIncomingDocument,
  }) {
    return paymentRepository.getPaymentsBetweenUsersPaginated(
      villaId: villaId,
      user1: currentUserId,
      user2: otherUserId,
      limit: limit,
      lastOutgoingDocument: lastOutgoingDocument,
      lastIncomingDocument: lastIncomingDocument,
    );
  }
}
