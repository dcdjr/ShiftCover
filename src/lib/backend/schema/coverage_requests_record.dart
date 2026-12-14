import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Collection coverage_requests
class CoverageRequestsRecord extends FirestoreRecord {
  CoverageRequestsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "workplaceId" field.
  String? _workplaceId;
  String get workplaceId => _workplaceId ?? '';
  bool hasWorkplaceId() => _workplaceId != null;

  // "shiftId" field.
  String? _shiftId;
  String get shiftId => _shiftId ?? '';
  bool hasShiftId() => _shiftId != null;

  // "requesterUid" field.
  String? _requesterUid;
  String get requesterUid => _requesterUid ?? '';
  bool hasRequesterUid() => _requesterUid != null;

  // "requesterName" field.
  String? _requesterName;
  String get requesterName => _requesterName ?? '';
  bool hasRequesterName() => _requesterName != null;

  // "jobRole" field.
  String? _jobRole;
  String get jobRole => _jobRole ?? '';
  bool hasJobRole() => _jobRole != null;

  // "startAt" field.
  DateTime? _startAt;
  DateTime? get startAt => _startAt;
  bool hasStartAt() => _startAt != null;

  // "endAt" field.
  DateTime? _endAt;
  DateTime? get endAt => _endAt;
  bool hasEndAt() => _endAt != null;

  // "note" field.
  String? _note;
  String get note => _note ?? '';
  bool hasNote() => _note != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "createdAt" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "claimedByUid" field.
  String? _claimedByUid;
  String get claimedByUid => _claimedByUid ?? '';
  bool hasClaimedByUid() => _claimedByUid != null;

  // "claimedByName" field.
  String? _claimedByName;
  String get claimedByName => _claimedByName ?? '';
  bool hasClaimedByName() => _claimedByName != null;

  // "reviewedByUid" field.
  String? _reviewedByUid;
  String get reviewedByUid => _reviewedByUid ?? '';
  bool hasReviewedByUid() => _reviewedByUid != null;

  // "reviewedByName" field.
  String? _reviewedByName;
  String get reviewedByName => _reviewedByName ?? '';
  bool hasReviewedByName() => _reviewedByName != null;

  // "reviewedAt" field.
  DateTime? _reviewedAt;
  DateTime? get reviewedAt => _reviewedAt;
  bool hasReviewedAt() => _reviewedAt != null;

  // "withdrawnAt" field.
  DateTime? _withdrawnAt;
  DateTime? get withdrawnAt => _withdrawnAt;
  bool hasWithdrawnAt() => _withdrawnAt != null;

  // "warned24h" field.
  bool? _warned24h;
  bool get warned24h => _warned24h ?? false;
  bool hasWarned24h() => _warned24h != null;

  // "warned2h" field.
  bool? _warned2h;
  bool get warned2h => _warned2h ?? false;
  bool hasWarned2h() => _warned2h != null;

  // "approvalReminderSent" field.
  bool? _approvalReminderSent;
  bool get approvalReminderSent => _approvalReminderSent ?? false;
  bool hasApprovalReminderSent() => _approvalReminderSent != null;

  // "reminderSent" field.
  bool? _reminderSent;
  bool get reminderSent => _reminderSent ?? false;
  bool hasReminderSent() => _reminderSent != null;

  void _initializeFields() {
    _workplaceId = snapshotData['workplaceId'] as String?;
    _shiftId = snapshotData['shiftId'] as String?;
    _requesterUid = snapshotData['requesterUid'] as String?;
    _requesterName = snapshotData['requesterName'] as String?;
    _jobRole = snapshotData['jobRole'] as String?;
    _startAt = snapshotData['startAt'] as DateTime?;
    _endAt = snapshotData['endAt'] as DateTime?;
    _note = snapshotData['note'] as String?;
    _status = snapshotData['status'] as String?;
    _createdAt = snapshotData['createdAt'] as DateTime?;
    _claimedByUid = snapshotData['claimedByUid'] as String?;
    _claimedByName = snapshotData['claimedByName'] as String?;
    _reviewedByUid = snapshotData['reviewedByUid'] as String?;
    _reviewedByName = snapshotData['reviewedByName'] as String?;
    _reviewedAt = snapshotData['reviewedAt'] as DateTime?;
    _withdrawnAt = snapshotData['withdrawnAt'] as DateTime?;
    _warned24h = snapshotData['warned24h'] as bool?;
    _warned2h = snapshotData['warned2h'] as bool?;
    _approvalReminderSent = snapshotData['approvalReminderSent'] as bool?;
    _reminderSent = snapshotData['reminderSent'] as bool?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('coverage_requests');

  static Stream<CoverageRequestsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => CoverageRequestsRecord.fromSnapshot(s));

  static Future<CoverageRequestsRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => CoverageRequestsRecord.fromSnapshot(s));

  static CoverageRequestsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      CoverageRequestsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static CoverageRequestsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      CoverageRequestsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'CoverageRequestsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is CoverageRequestsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createCoverageRequestsRecordData({
  String? workplaceId,
  String? shiftId,
  String? requesterUid,
  String? requesterName,
  String? jobRole,
  DateTime? startAt,
  DateTime? endAt,
  String? note,
  String? status,
  DateTime? createdAt,
  String? claimedByUid,
  String? claimedByName,
  String? reviewedByUid,
  String? reviewedByName,
  DateTime? reviewedAt,
  DateTime? withdrawnAt,
  bool? warned24h,
  bool? warned2h,
  bool? approvalReminderSent,
  bool? reminderSent,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'workplaceId': workplaceId,
      'shiftId': shiftId,
      'requesterUid': requesterUid,
      'requesterName': requesterName,
      'jobRole': jobRole,
      'startAt': startAt,
      'endAt': endAt,
      'note': note,
      'status': status,
      'createdAt': createdAt,
      'claimedByUid': claimedByUid,
      'claimedByName': claimedByName,
      'reviewedByUid': reviewedByUid,
      'reviewedByName': reviewedByName,
      'reviewedAt': reviewedAt,
      'withdrawnAt': withdrawnAt,
      'warned24h': warned24h,
      'warned2h': warned2h,
      'approvalReminderSent': approvalReminderSent,
      'reminderSent': reminderSent,
    }.withoutNulls,
  );

  return firestoreData;
}

class CoverageRequestsRecordDocumentEquality
    implements Equality<CoverageRequestsRecord> {
  const CoverageRequestsRecordDocumentEquality();

  @override
  bool equals(CoverageRequestsRecord? e1, CoverageRequestsRecord? e2) {
    return e1?.workplaceId == e2?.workplaceId &&
        e1?.shiftId == e2?.shiftId &&
        e1?.requesterUid == e2?.requesterUid &&
        e1?.requesterName == e2?.requesterName &&
        e1?.jobRole == e2?.jobRole &&
        e1?.startAt == e2?.startAt &&
        e1?.endAt == e2?.endAt &&
        e1?.note == e2?.note &&
        e1?.status == e2?.status &&
        e1?.createdAt == e2?.createdAt &&
        e1?.claimedByUid == e2?.claimedByUid &&
        e1?.claimedByName == e2?.claimedByName &&
        e1?.reviewedByUid == e2?.reviewedByUid &&
        e1?.reviewedByName == e2?.reviewedByName &&
        e1?.reviewedAt == e2?.reviewedAt &&
        e1?.withdrawnAt == e2?.withdrawnAt &&
        e1?.warned24h == e2?.warned24h &&
        e1?.warned2h == e2?.warned2h &&
        e1?.approvalReminderSent == e2?.approvalReminderSent &&
        e1?.reminderSent == e2?.reminderSent;
  }

  @override
  int hash(CoverageRequestsRecord? e) => const ListEquality().hash([
        e?.workplaceId,
        e?.shiftId,
        e?.requesterUid,
        e?.requesterName,
        e?.jobRole,
        e?.startAt,
        e?.endAt,
        e?.note,
        e?.status,
        e?.createdAt,
        e?.claimedByUid,
        e?.claimedByName,
        e?.reviewedByUid,
        e?.reviewedByName,
        e?.reviewedAt,
        e?.withdrawnAt,
        e?.warned24h,
        e?.warned2h,
        e?.approvalReminderSent,
        e?.reminderSent
      ]);

  @override
  bool isValidKey(Object? o) => o is CoverageRequestsRecord;
}
