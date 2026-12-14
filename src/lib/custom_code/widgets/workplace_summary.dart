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
import 'package:go_router/go_router.dart';

import 'coverage_navigation.dart';

class WorkplaceSummary extends StatefulWidget {
  const WorkplaceSummary({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<WorkplaceSummary> createState() => _WorkplaceSummaryState();
}

class _WorkplaceSummaryState extends State<WorkplaceSummary> {
  int _retry = 0;
  Widget _notice(String message, {bool retry = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          if (retry)
            TextButton(
              onPressed: () => setState(() => _retry++),
              child: const Text('Retry'),
            ),
          TextButton(
            onPressed: () => context.goNamed('MyShifts'),
            child: const Text('Go to My Shifts'),
          ),
        ],
      );
  @override
  Widget build(BuildContext context) => CoverageNavigation.themed(context, (
        context,
      ) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) return _notice('Sign in to view your workplace.');
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            key: ValueKey(_retry),
            stream: FirebaseFirestore.instance
                .collection('workplace_members')
                .doc(uid)
                .snapshots(),
            builder: (context, member) {
              if (member.hasError)
                return _notice(
                  'Could not load your workplace. Check your connection and retry.',
                  retry: true,
                );
              if (!member.hasData) return const LinearProgressIndicator();
              final m = member.data!.data();
              if (m == null)
                return _notice(
                  'You have not connected to a workplace yet. Create or join one from My Shifts.',
                );
              if (m['active'] != true)
                return _notice(
                  'Your workplace access is inactive. Contact your manager.',
                );
              final id = m['workplaceId'];
              if (id is! String || id.isEmpty)
                return _notice(
                  'Your workplace connection is incomplete. Contact your manager.',
                );
              return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('workplaces')
                    .doc(id)
                    .snapshots(),
                builder: (context, workplace) {
                  if (workplace.hasError)
                    return _notice(
                      'Could not load the workplace name. Check your connection and retry.',
                      retry: true,
                    );
                  if (!workplace.hasData)
                    return const LinearProgressIndicator();
                  if (!workplace.data!.exists)
                    return _notice(
                      'This workplace is unavailable. Contact your manager.',
                    );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Workplace',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        CoverageNavigation.text(
                          workplace.data!.data()?['name'],
                          fallback: 'Workplace',
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m['role'] == 'manager'
                            ? 'Workplace manager'
                            : 'Team member',
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      });
}
