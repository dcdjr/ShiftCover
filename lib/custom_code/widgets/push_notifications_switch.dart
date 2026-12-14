// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/flutter_flow/flutter_flow_theme.dart';

// "Push notifications" switch saved to users/{uid}.notificationsEnabled.
// A missing field counts as on. In-app notifications are always created.
class PushNotificationsSwitch extends StatefulWidget {
  const PushNotificationsSwitch({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<PushNotificationsSwitch> createState() =>
      _PushNotificationsSwitchState();
}

class _PushNotificationsSwitchState extends State<PushNotificationsSwitch> {
  bool? _pending;

  Future<void> _save(DocumentReference ref, bool value) async {
    setState(() => _pending = value);
    try {
      await ref.set({'notificationsEnabled': value}, SetOptions(merge: true));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not save your notification setting. Check your connection and try again.')));
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    return SizedBox(
      width: widget.width,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snap) {
          final stored = snap.data?.data()?['notificationsEnabled'];
          final enabled = _pending ?? (stored is bool ? stored : true);
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Push notifications',
                        style: theme.bodyMedium
                            .copyWith(color: theme.primaryText)),
                    const SizedBox(height: 4),
                    Text(
                        snap.hasError
                            ? 'Could not load this setting. Reopen Profile to try again.'
                            : 'You still see every update in Notifications.',
                        style: theme.bodySmall
                            .copyWith(color: theme.secondaryText)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Semantics(
                label: 'Push notifications',
                child: Switch(
                  value: enabled,
                  activeColor: theme.primary,
                  onChanged: snap.hasError || !snap.hasData || _pending != null
                      ? null
                      : (v) => _save(ref, v),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
