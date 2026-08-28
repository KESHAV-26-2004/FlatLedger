import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment_model.dart';

class PaymentPage {
  final List<PaymentModel> payments;

  final DocumentSnapshot? lastOutgoingDocument;

  final DocumentSnapshot? lastIncomingDocument;

  final bool hasMore;

  PaymentPage({
    required this.payments,
    required this.lastOutgoingDocument,
    required this.lastIncomingDocument,
    required this.hasMore,
  });
}

class _PaymentCandidate {
  final PaymentModel payment;

  final DocumentSnapshot document;

  final bool outgoing;

  const _PaymentCandidate({
    required this.payment,
    required this.document,
    required this.outgoing,
  });
}

class PaymentRepository {
  final FirebaseFirestore firestore;

  PaymentRepository({
    FirebaseFirestore? firestore,
  }) : firestore = firestore ?? FirebaseFirestore.instance;

  // ===========================================================
  // CREATE PAYMENT
  // ===========================================================

  Future<String> createPayment(
      PaymentModel payment,
      ) async {
    final ref = await firestore
        .collection("payments")
        .add(
      payment.toMap(),
    );

    return ref.id;
  }

  // ===========================================================
  // OLD METHOD
  //
  // Kept for future use.
  // ===========================================================

  Future<List<PaymentModel>> getPaymentsBetweenUsers({
    required String user1,
    required String user2,
  }) async {
    final snapshot = await firestore
        .collection("payments")
        .where(
      "fromUserId",
      whereIn: [
        user1,
        user2,
      ],
    )
        .get();

    return snapshot.docs
        .map(
          (doc) => PaymentModel.fromMap(
        doc.data(),
        doc.id,
      ),
    )
        .where(
          (payment) =>
      (
          payment.fromUserId == user1 &&
              payment.toUserId == user2
      ) ||
          (
              payment.fromUserId == user2 &&
                  payment.toUserId == user1
          ),
    )
        .toList();
  }

  // ===========================================================
  // PAGINATED PERSON PAYMENTS
  //
  // Only payments between these two users.
  //
  // Only payments from the requested villa.
  //
  // First page:
  //     4 payments
  //
  // Load more:
  //     15 payments
  //
  // ===========================================================

  Future<PaymentPage> getPaymentsBetweenUsersPaginated({
    required String villaId,
    required String user1,
    required String user2,
    int limit = 4,
    DocumentSnapshot? lastOutgoingDocument,
    DocumentSnapshot? lastIncomingDocument,
  }) async {

    // =========================================================
    // OUTGOING
    //
    // user1 -> user2
    // =========================================================

    Query outgoingQuery = firestore
        .collection("payments")
        .where(
      "villaId",
      isEqualTo: villaId,
    )
        .where(
      "fromUserId",
      isEqualTo: user1,
    )
        .where(
      "toUserId",
      isEqualTo: user2,
    )
        .orderBy(
      "createdAt",
      descending: true,
    )
        .limit(limit);

    // =========================================================
    // INCOMING
    //
    // user2 -> user1
    // =========================================================

    Query incomingQuery = firestore
        .collection("payments")
        .where(
      "villaId",
      isEqualTo: villaId,
    )
        .where(
      "fromUserId",
      isEqualTo: user2,
    )
        .where(
      "toUserId",
      isEqualTo: user1,
    )
        .orderBy(
      "createdAt",
      descending: true,
    )
        .limit(limit);

    // =========================================================
    // CURSORS
    // =========================================================

    if (lastOutgoingDocument != null) {
      outgoingQuery = outgoingQuery.startAfterDocument(
        lastOutgoingDocument,
      );
    }

    if (lastIncomingDocument != null) {
      incomingQuery = incomingQuery.startAfterDocument(
        lastIncomingDocument,
      );
    }

    // =========================================================
    // FETCH BOTH DIRECTIONS
    // =========================================================

    final snapshots = await Future.wait([
      outgoingQuery.get(),
      incomingQuery.get(),
    ]);

    final outgoingSnapshot = snapshots[0];

    final incomingSnapshot = snapshots[1];

    // =========================================================
    // CONVERT TO CANDIDATES
    // =========================================================

    final candidates = <_PaymentCandidate>[];

    for (final doc in outgoingSnapshot.docs) {
      final payment = PaymentModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      if (payment.voided) {
        continue;
      }

      candidates.add(
        _PaymentCandidate(
          payment: payment,
          document: doc,
          outgoing: true,
        ),
      );
    }

    for (final doc in incomingSnapshot.docs) {
      final payment = PaymentModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      if (payment.voided) {
        continue;
      }

      candidates.add(
        _PaymentCandidate(
          payment: payment,
          document: doc,
          outgoing: false,
        ),
      );
    }

    // =========================================================
    // NEWEST FIRST
    // =========================================================

    candidates.sort(
          (a, b) {
        return b.payment.createdAt.compareTo(
          a.payment.createdAt,
        );
      },
    );

    // =========================================================
    // TAKE ONLY REQUESTED PAGE SIZE
    // =========================================================

    final pageCandidates =
    candidates.take(limit).toList();

    // =========================================================
    // ADVANCE CURSORS
    //
    // IMPORTANT:
    //
    // We advance a direction only to the LAST document from
    // that direction that was actually consumed by this page.
    // =========================================================

    DocumentSnapshot? nextOutgoingDocument;

    DocumentSnapshot? nextIncomingDocument;

    for (final candidate in pageCandidates) {
      if (candidate.outgoing) {
        nextOutgoingDocument = candidate.document;
      } else {
        nextIncomingDocument = candidate.document;
      }
    }

    // =========================================================
    // HAS MORE
    //
    // If either direction still has another document available,
    // there may be more payments.
    //
    // We deliberately use the raw Firestore page size here,
    // because voided records may have been filtered locally.
    // =========================================================

    final outgoingHasMore =
        outgoingSnapshot.docs.length == limit;

    final incomingHasMore =
        incomingSnapshot.docs.length == limit;

    final hasMore =
        candidates.length > limit ||
            outgoingHasMore ||
            incomingHasMore;

    // =========================================================
    // RESULT
    // =========================================================

    return PaymentPage(
      payments: pageCandidates
          .map(
            (candidate) => candidate.payment,
      )
          .toList(),

      lastOutgoingDocument:
      nextOutgoingDocument,

      lastIncomingDocument:
      nextIncomingDocument,

      hasMore:
      hasMore,
    );
  }

  // ===========================================================
  // UPDATE PAYMENT
  // ===========================================================

  Future<void> updatePayment(
      String id,
      Map<String, dynamic> data,
      ) async {
    await firestore
        .collection("payments")
        .doc(id)
        .update(data);
  }

  // ===========================================================
  // GET PAYMENTS BY OBLIGATION
  //
  // Kept unchanged for future use.
  // ===========================================================

  Future<List<PaymentModel>> getPaymentsByObligation(
      String obligationId,
      ) async {
    final snapshot =
    await firestore
        .collection("payments")
        .get();

    return snapshot.docs
        .map(
          (doc) => PaymentModel.fromMap(
        doc.data(),
        doc.id,
      ),
    )
        .where(
          (payment) =>
      payment.obligationAllocations
          .containsKey(obligationId) &&
          !payment.voided,
    )
        .toList();
  }

  // ===========================================================
  // REVERSE PAYMENT
  // ===========================================================

  Future<void> reversePayment(
      PaymentModel payment,
      ) async {
    await updatePayment(
      payment.id,
      {
        "voided": true,
      },
    );

    final reversePayment = PaymentModel(
      id: "",
      villaId: payment.villaId,
      fromUserId: payment.toUserId,
      toUserId: payment.fromUserId,
      amount: payment.amount,
      obligationAllocations:
      payment.obligationAllocations,
      note: "Reversal of payment",
      reversalForPaymentId: payment.id,
      createdAt: DateTime.now(),
    );

    await createPayment(
      reversePayment,
    );
  }
}