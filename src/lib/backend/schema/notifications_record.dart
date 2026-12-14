import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Collection notifications
class NotificationsRecord extends FirestoreRecord {
  NotificationsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "recipient" field.
  DocumentReference? _recipient;
  DocumentReference? get recipient => _recipient;
  bool hasRecipient() => _recipient != null;

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  bool hasTitle() => _title != null;

  // "body" field.
  String? _body;
  String get body => _body ?? '';
  bool hasBody() => _body != null;

  // "type" field.
  String? _type;
  String get type => _type ?? '';
  bool hasType() => _type != null;

  // "requestRef" field.
  DocumentReference? _requestRef;
  DocumentReference? get requestRef => _requestRef;
  bool hasRequestRef() => _requestRef != null;

  // "createdAt" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "read" field.
  bool? _read;
  bool get read => _read ?? false;
  bool hasRead() => _read != null;

  // "requestId" field.
  String? _requestId;
  String get requestId => _requestId ?? '';
  bool hasRequestId() => _requestId != null;

  void _initializeFields() {
    _recipient = snapshotData['recipient'] as DocumentReference?;
    _title = snapshotData['title'] as String?;
    _body = snapshotData['body'] as String?;
    _type = snapshotData['type'] as String?;
    _requestRef = snapshotData['requestRef'] as DocumentReference?;
    _createdAt = snapshotData['createdAt'] as DateTime?;
    _read = snapshotData['read'] as bool?;
    _requestId = snapshotData['requestId'] as String?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('notifications');

  static Stream<NotificationsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => NotificationsRecord.fromSnapshot(s));

  static Future<NotificationsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => NotificationsRecord.fromSnapshot(s));

  static NotificationsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      NotificationsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static NotificationsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      NotificationsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'NotificationsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is NotificationsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createNotificationsRecordData({
  DocumentReference? recipient,
  String? title,
  String? body,
  String? type,
  DocumentReference? requestRef,
  DateTime? createdAt,
  bool? read,
  String? requestId,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'recipient': recipient,
      'title': title,
      'body': body,
      'type': type,
      'requestRef': requestRef,
      'createdAt': createdAt,
      'read': read,
      'requestId': requestId,
    }.withoutNulls,
  );

  return firestoreData;
}

class NotificationsRecordDocumentEquality
    implements Equality<NotificationsRecord> {
  const NotificationsRecordDocumentEquality();

  @override
  bool equals(NotificationsRecord? e1, NotificationsRecord? e2) {
    return e1?.recipient == e2?.recipient &&
        e1?.title == e2?.title &&
        e1?.body == e2?.body &&
        e1?.type == e2?.type &&
        e1?.requestRef == e2?.requestRef &&
        e1?.createdAt == e2?.createdAt &&
        e1?.read == e2?.read &&
        e1?.requestId == e2?.requestId;
  }

  @override
  int hash(NotificationsRecord? e) => const ListEquality().hash([
        e?.recipient,
        e?.title,
        e?.body,
        e?.type,
        e?.requestRef,
        e?.createdAt,
        e?.read,
        e?.requestId
      ]);

  @override
  bool isValidKey(Object? o) => o is NotificationsRecord;
}
