// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Marks every unread notification of the signed-in user as read.
Future<void> markAllNotificationsRead(BuildContext context) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  final db = FirebaseFirestore.instance;
  try {
    final unread = await db
        .collection('notifications')
        .where('recipient', isEqualTo: db.collection('users').doc(uid))
        .where('read', isEqualTo: false)
        .get();
    for (var i = 0; i < unread.docs.length; i += 400) {
      final batch = db.batch();
      for (final doc in unread.docs.skip(i).take(400)) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not mark notifications as read. Check your connection and try again.')));
    }
  }
}
