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

import 'dart:async';

import 'package:flutter/material.dart';

import 'coverage_navigation.dart';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

class CoverageRequestForm extends StatefulWidget {
  const CoverageRequestForm({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<CoverageRequestForm> createState() => _CoverageRequestFormState();
}

class _CoverageRequestFormState extends State<CoverageRequestForm>
    with CoverageAvailabilityClock<CoverageRequestForm> {
  final _note = TextEditingController();
  final Set<String> _eligibleIds = {};
  bool _creationLogged = false;
  String? _selected, _error;
  String _operationId =
      FirebaseFirestore.instance.collection('coverage_requests').doc().id;
  bool _saving = false;
  int _retry = 0;
  bool _recommending = false;
  String? _recommendationError, _explanationSource;
  List<Map<String, dynamic>> _recommendations = [];
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selected ??= GoRouterState.of(context).uri.queryParameters['shiftId'];
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _post({String? targetUid}) async {
    if (_saving) return;
    try {
      unawaited(
        FirebaseAnalytics.instance.logEvent(
          name: 'request_coverage_clicked',
          parameters: {
            'screen_name': 'RequestCoverage',
            'button_name': 'post_shift_request',
          },
        ).catchError((Object _) {}),
      );
    } catch (_) {
      // Analytics initialization must not prevent validation or posting.
    }
    if (_selected == null || !_eligibleIds.contains(_selected)) {
      setState(
        () => _error =
            'Choose an upcoming assigned shift without an open request. Refresh My Shifts if your schedule has changed.',
      );
      return;
    }
    if (_note.text.length > 1000) {
      setState(() => _error = 'Keep your note within 1000 characters.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('shiftCoverWorkplace')
          .call({
        'operation': 'requestCoverage',
        'id': _operationId,
        'shiftId': _selected,
        'note': _note.text,
        'targetUid': targetUid,
      });
      if (result.data['created'] == true && !_creationLogged) {
        _creationLogged = true;
        try {
          unawaited(
            FirebaseAnalytics.instance.logEvent(
              name: 'coverage_requested',
              parameters: {
                'screen_name': 'RequestCoverage',
                'button_name': 'post_shift_request',
                'request_id': result.data['requestId'] as String,
              },
            ).catchError((Object _) {}),
          );
        } catch (_) {
          // A saved request remains successful if Analytics is unavailable.
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        CoverageNavigation.feedback(
          context,
          content: Text(
            result.data['created'] == true
                ? 'Shift request posted. You remain responsible until approval.'
                : 'An existing request was found. Opening its current status.',
          ),
        ),
      );
      context.goNamed(
        'RequestStatus',
        queryParameters: {'requestId': result.data['requestId'] as String},
      );
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _error = CoverageNavigation.functionError(e));
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'The server did not confirm your request. Check your connection and retry.',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _generateRecommendations() async {
    final selected = _selected;
    final operationId = _operationId;
    if (_recommending || selected == null || !_eligibleIds.contains(selected))
      return;
    setState(() {
      _recommending = true;
      _recommendationError = null;
      _recommendations = [];
      _explanationSource = null;
    });
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('shiftCoverRecommendations')
          .call({'shiftId': selected});
      if (!mounted || _selected != selected || _operationId != operationId)
        return;
      final data = Map<String, dynamic>.from(result.data as Map);
      setState(() {
        _recommendations = (data['candidates'] as List)
            .map((c) => Map<String, dynamic>.from(c as Map))
            .toList();
        _explanationSource = data['explanationSource'] as String?;
      });
    } on FirebaseFunctionsException catch (e) {
      if (mounted && _selected == selected && _operationId == operationId)
        setState(
          () => _recommendationError = e.code == 'not-found'
              ? 'Recommendations are not configured yet. You can still post a request to your workplace.'
              : e.message ?? 'Could not generate recommendations. Try again.',
        );
    } catch (_) {
      if (mounted && _selected == selected && _operationId == operationId)
        setState(
          () => _recommendationError =
              'Could not load recommendations. Check your connection and retry.',
        );
    } finally {
      if (mounted) setState(() => _recommending = false);
    }
  }

  Widget _recommendationPanel(bool valid) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Find a replacement',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Recommendations check workplace membership, recorded qualifications, availability and scheduling conflicts. Nothing is sent until you choose Request coverage.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: valid && !_saving && !_recommending
                ? _generateRecommendations
                : null,
            icon: const Icon(Icons.people_outline),
            label: Text(
              _recommending ? 'Checking coworkers…' : 'Recommend coworkers',
            ),
          ),
          if (_recommending) const LinearProgressIndicator(),
          if (_recommendationError != null)
            Text(
              _recommendationError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_explanationSource != null) ...[
            const SizedBox(height: 12),
            Text(
              _explanationSource == 'ai_assisted'
                  ? 'AI-assisted explanations · ranked using scheduling rules'
                  : 'Scheduling recommendations · AI explanations unavailable',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (_recommendations.isEmpty)
              const Text(
                'No eligible coworkers were found. You can still post a workplace request; eligibility is checked before anyone accepts.',
              ),
            for (final person in _recommendations)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_outline),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${person['displayName']}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${person['explanation']}'),
                      const SizedBox(height: 8),
                      Text(
                        '${((person['scheduledMinutes'] as num? ?? 0) / 60).toStringAsFixed(1)} scheduled hours in the 7 days from this shift',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton(
                        onPressed: _saving || _recommending || !valid
                            ? null
                            : () => _post(targetUid: person['uid'] as String),
                        child:
                            const Text('Request coverage from this coworker'),
                      ),
                    ],
                  ),
                ),
              ),
            const Text(
              'Advisory only. Availability can change. The coworker must accept and a manager must approve.',
            ),
          ],
        ],
      );

  Widget _notice(String text) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text),
                TextButton(
                  onPressed: () => setState(() => _retry++),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => context.goNamed('MyShifts'),
                  child: const Text('Go to My Shifts'),
                ),
              ],
            ),
          ),
        ),
      );
  @override
  Widget build(BuildContext context) => CoverageNavigation.themed(
        context,
        (context) => CoverageNavigation.content(_build(context), maxWidth: 560),
      );

  Widget _build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _notice('Sign in to request coverage.');
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey('member-$_retry'),
        stream: FirebaseFirestore.instance
            .collection('workplace_members')
            .doc(uid)
            .snapshots(),
        builder: (context, m) {
          if (m.hasError) return _notice('Could not load your workplace.');
          if (!m.hasData)
            return const Center(child: CircularProgressIndicator());
          if (m.data!.data()?['active'] != true)
            return _notice('Create or join a workplace from My Shifts first.');
          if (!CoverageNavigation.validMembership(m.data!.data()))
            return _notice(
              'Your workplace connection is incomplete. Contact your manager.',
            );
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('shifts')
                .where('workplaceId', isEqualTo: m.data!.data()!['workplaceId'])
                .where('assigneeUid', isEqualTo: uid)
                .snapshots(),
            builder: (context, s) {
              if (s.hasError) return _notice('Could not load assigned shifts.');
              if (!s.hasData)
                return const Center(child: CircularProgressIndicator());
              refreshAt(
                s.data!.docs
                    .map((doc) => doc.data()['startAt'])
                    .whereType<Timestamp>()
                    .map((start) => start.toDate()),
              );
              final shifts = s.data!.docs
                  .where(
                    (d) =>
                        d.data()['startAt'] is Timestamp &&
                        d.data()['status'] != 'canceled' &&
                        (d.data()['startAt'] as Timestamp).toDate().isAfter(
                              DateTime.now(),
                            ) &&
                        (d.data()['activeRequestId'] == null ||
                            d.data()['activeRequestId'] == _operationId),
                  )
                  .toList()
                ..sort(
                  (a, b) => (a.data()['startAt'] as Timestamp).compareTo(
                    b.data()['startAt'] as Timestamp,
                  ),
                );
              _eligibleIds
                ..clear()
                ..addAll(shifts.map((d) => d.id));
              if (shifts.isEmpty)
                return _notice(
                  'No upcoming assigned shifts are available for a new request. Check existing requests in My Shifts, or ask your manager to assign your schedule.',
                );
              final valid = shifts.any((d) => d.id == _selected);
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Select one of your assigned shifts. Its job title and times come from the schedule.',
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(valid ? _selected : 'no-valid-shift'),
                    isExpanded: true,
                    initialValue: valid ? _selected : null,
                    decoration: const InputDecoration(
                      labelText: 'Assigned shift',
                    ),
                    items: shifts.map((d) {
                      final s = d.data();
                      final t = (s['startAt'] as Timestamp).toDate();
                      return DropdownMenuItem(
                        value: d.id,
                        child: Text(
                          '${s['jobRole']} - ${MaterialLocalizations.of(context).formatMediumDate(t)} ${TimeOfDay.fromDateTime(t).format(context)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: _saving
                        ? null
                        : (v) => setState(() {
                              _selected = v;
                              _recommendations = [];
                              _explanationSource = null;
                              _recommendationError = null;
                              _operationId = FirebaseFirestore.instance
                                  .collection('coverage_requests')
                                  .doc()
                                  .id;
                            }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _note,
                    enabled: !_saving,
                    maxLength: 1000,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 24),
                  _recommendationPanel(valid),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : () => _post(),
                    child: Text(
                      _saving ? 'Posting...' : 'Post request to workplace',
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
