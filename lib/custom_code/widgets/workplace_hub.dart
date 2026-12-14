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

import 'coverage_navigation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '/flutter_flow/flutter_flow_theme.dart';

/// Workplace setup and the assigned-shift home. Membership is server-owned.
class WorkplaceHub extends StatefulWidget {
  const WorkplaceHub({super.key, this.width, this.height});
  final double? width, height;
  @override
  State<WorkplaceHub> createState() => _WorkplaceHubState();
}

class _WorkplaceHubState extends State<WorkplaceHub>
    with CoverageAvailabilityClock<WorkplaceHub> {
  final _name = TextEditingController(), _invite = TextEditingController();
  bool _busy = false;
  int _retry = 0;
  String? _error;
  bool _history = false, _teamSchedule = false;
  final db = FirebaseFirestore.instance;
  @override
  void dispose() {
    _name.dispose();
    _invite.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _call(Map<String, dynamic> data) async {
    if (_busy) return null;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await FirebaseFunctions.instance
          .httpsCallable('shiftCoverWorkplace')
          .call(data);
      return Map<String, dynamic>.from(r.data as Map);
    } on FirebaseFunctionsException catch (e) {
      if (mounted)
        setState(
          () => _error = e.code == 'not-found'
              ? 'Workplace setup is temporarily unavailable. Please try again later.'
              : CoverageNavigation.functionError(e),
        );
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'The server did not confirm the change. Check your connection and retry.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return null;
  }

  Widget _notice(String message) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message),
                TextButton(
                  onPressed: () => setState(() => _retry++),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => context.goNamed('Profile'),
                  child: const Text('Profile'),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => CoverageNavigation.themed(
        context,
        (context) => CoverageNavigation.content(_build(context)),
      );

  Widget _build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _notice('Sign in to view your workplace.');
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey('membership-$_retry'),
        stream: db.collection('workplace_members').doc(uid).snapshots(),
        builder: (context, s) {
          if (s.hasError)
            return _notice(
              'Could not load your workplace. Check your connection and retry.',
            );
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          final m = s.data!.data();
          if (m == null)
            return CoverageNavigation.content(_setup(), maxWidth: 560);
          if (m['active'] != true)
            return _notice(
              'Your workplace access is inactive. Contact your manager.',
            );
          if (!CoverageNavigation.validMembership(m))
            return _notice(
              'Your workplace connection is incomplete. Contact your manager.',
            );
          return _schedule(
            uid,
            m['workplaceId'] as String,
            m['role'] == 'manager',
          );
        },
      ),
    );
  }

  Widget _setup() => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Set up your workplace',
              style: CoverageNavigation.materialTheme(context)
                  .textTheme
                  .titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'Managing a team? Create your workplace below. You automatically become its manager and can invite coworkers, assign shifts, and approve coverage. Joining an existing team? Use its invite code.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              enabled: !_busy,
              maxLines: 1,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Workplace name'),
            ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final result = await _call({
                        'operation': 'createWorkplace',
                        'name': _name.text,
                      });
                      if (result != null && mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          CoverageNavigation.feedback(
                            context,
                            content: Text(
                              'Workplace created. You are its manager.',
                            ),
                          ),
                        );
                    },
              child: const Text('Create workplace as manager'),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _invite,
              enabled: !_busy,
              maxLines: 1,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Invite code'),
            ),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final result = await _call({
                        'operation': 'joinWorkplace',
                        'code': _invite.text,
                      });
                      if (result != null && mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          CoverageNavigation.feedback(
                            context,
                            content: Text(
                              result['role'] == 'manager'
                                  ? 'You joined as a workplace manager.'
                                  : 'You joined the workplace.',
                            ),
                          ),
                        );
                    },
              child: const Text('Join workplace'),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(
                  color: CoverageNavigation.materialTheme(context)
                      .colorScheme
                      .error,
                ),
              ),
          ],
        ),
      );

  Widget _schedule(String uid, String workplace, bool manager) => ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              manager ? 'Workplace manager' : 'Team member',
              style: CoverageNavigation.materialTheme(context)
                  .textTheme
                  .titleMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => context.pushNamed('RequestStatus'),
                  child: const Text('My coverage requests'),
                ),
                if (!manager)
                  OutlinedButton(
                    onPressed: _busy ? null : _acceptManagerInvite,
                    child: const Text('Accept manager invite'),
                  ),
                if (manager) ...[
                  FilledButton(
                    onPressed: _busy ? null : () => _assign(workplace),
                    child: const Text('Assign shift'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _generateInvite,
                    child: const Text('Invite coworker'),
                  ),
                  OutlinedButton(
                    onPressed: () => context.goNamed('ManagerApprovals'),
                    child: const Text('Approvals'),
                  ),
                ],
              ],
            ),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
          if (_busy) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CoverageNavigation.historyTabs(
                  history: _history,
                  onChanged: (value) => setState(() => _history = value),
                ),
                if (manager)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('View team schedule'),
                    subtitle: const Text('Manage shifts for your workplace'),
                    value: _teamSchedule,
                    onChanged: (value) => setState(() => _teamSchedule = value),
                  ),
                if (_history)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Past means the scheduled time has ended. Attendance is not recorded. Coverage activity remains in My coverage requests.',
                    ),
                  ),
                TextButton.icon(
                  onPressed: () => context.goNamed('OpenShifts'),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Find available shifts'),
                ),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            key: ValueKey('shifts-$workplace-$_retry'),
            stream: (manager && _teamSchedule
                    ? db
                        .collection('shifts')
                        .where('workplaceId', isEqualTo: workplace)
                    : !_history
                        ? db
                            .collection('shifts')
                            .where('workplaceId', isEqualTo: workplace)
                            .where('assigneeUid', isEqualTo: uid)
                        : db.collection('shifts').where(
                              Filter.and(
                                Filter('workplaceId', isEqualTo: workplace),
                                Filter.or(
                                  Filter('assigneeUid', isEqualTo: uid),
                                  Filter('originalAssigneeUid', isEqualTo: uid),
                                  Filter('participantUids', arrayContains: uid),
                                ),
                              ),
                            ))
                .snapshots(),
            builder: (context, s) {
              if (s.hasError)
                return _notice(
                  'Could not load assigned shifts. Check your connection and retry.',
                );
              if (!s.hasData)
                return const Center(child: CircularProgressIndicator());
              refreshAt(
                s.data!.docs
                    .expand(
                        (doc) => [doc.data()['startAt'], doc.data()['endAt']])
                    .whereType<Timestamp>()
                    .map((time) => time.toDate()),
              );
              final shifts = s.data!.docs.where((doc) {
                final d = doc.data(), end = d['endAt'];
                final archived = d['status'] == 'canceled' ||
                    (end is Timestamp &&
                        !end.toDate().isAfter(DateTime.now())) ||
                    (!(manager && _teamSchedule) && d['assigneeUid'] != uid);
                return _history ? archived : !archived;
              }).toList()
                ..sort((a, b) {
                  final av = a.data()['startAt'], bv = b.data()['startAt'];
                  final order =
                      (av is Timestamp ? av.millisecondsSinceEpoch : 0)
                          .compareTo(
                              bv is Timestamp ? bv.millisecondsSinceEpoch : 0);
                  return _history ? -order : order;
                });
              if (shifts.isEmpty)
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _history
                          ? 'No shift history yet. Past, covered and canceled shifts will appear here.'
                          : manager
                              ? 'No upcoming shifts assigned to you. Use Assign shift to create your team’s schedule.'
                              : 'No upcoming shifts assigned to you. Ask your manager to assign your schedule.',
                    ),
                  ),
                );
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: shifts.length,
                itemBuilder: (context, i) {
                  return _ShiftTile(
                    data: shifts[i].data(),
                    next: !_history && i == 0,
                    onDetails: () =>
                        _details(shifts[i].reference, uid, manager),
                  );
                },
              );
            },
          ),
        ],
      );

  Future<void> _details(
    DocumentReference<Map<String, dynamic>> ref,
    String uid,
    bool manager,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: const Text('Shift details'),
          content: SizedBox(
            width: 480,
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: ref.snapshots(),
              builder: (c, snap) {
                if (snap.hasError)
                  return const Text(
                    'Could not load this shift. Close and try again.',
                  );
                if (!snap.hasData)
                  return const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator()),
                  );
                final d = snap.data!.data();
                if (d == null) return const Text('Shift is unavailable.');
                final start = d['startAt'];
                final future = start is Timestamp &&
                    start.toDate().isAfter(DateTime.now());
                final canceled = d['status'] == 'canceled';
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ShiftTile(data: d),
                      if (d['originalAssigneeName'] != null &&
                          d['originalAssigneeUid'] != d['assigneeUid'])
                        Text(
                          'Originally assigned to ${d['originalAssigneeName']}',
                        ),
                      if (canceled) ...[
                        Text(
                          'Canceled by ${d['canceledByName'] ?? 'Workplace manager'}',
                        ),
                        Text(
                          '${d['cancellationReason'] ?? 'Reason not recorded'}',
                        ),
                        Text(CoverageNavigation.date(context, d['canceledAt'])),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (d['activeRequestId'] != null ||
                              d['lastCoverageRequestId'] != null)
                            OutlinedButton(
                              onPressed: () {
                                Navigator.pop(c);
                                context.pushNamed(
                                  'RequestStatus',
                                  queryParameters: {
                                    'requestId': (d['activeRequestId'] ??
                                        d['lastCoverageRequestId']) as String,
                                  },
                                );
                              },
                              child: const Text('View coverage status'),
                            ),
                          if (future &&
                              !canceled &&
                              d['assigneeUid'] == uid &&
                              d['activeRequestId'] == null)
                            FilledButton(
                              onPressed: () {
                                Navigator.pop(c);
                                context.pushNamed(
                                  'RequestCoverage',
                                  queryParameters: {'shiftId': ref.id},
                                );
                              },
                              child: const Text('Request coverage'),
                            ),
                          if (manager && future && !canceled)
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      Navigator.pop(c);
                                      _cancelShift(ref.id);
                                    },
                              child: const Text('Cancel scheduled shift'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        canceled
                            ? 'This shift was canceled. Its history is preserved.'
                            : 'Withdrawing a coverage request keeps this shift scheduled. Only a workplace manager can cancel the shift itself.',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelShift(String shiftId) async {
    String reason = '';
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: const Text('Cancel scheduled shift?'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'This cancels the actual shift and closes its pending coverage request. The assignment and coverage history are preserved.',
                  ),
                  TextFormField(
                    maxLength: 300,
                    maxLines: 3,
                    onChanged: (value) => reason = value,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a reason.'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Reason (required)',
                      errorMaxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep shift'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(c, true);
              },
              child: const Text('Cancel shift'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    if (reason.trim().isEmpty) {
      setState(
        () => _error =
            'Enter a cancellation reason. Open the shift to try again.',
      );
      return;
    }
    final result = await _call({
      'operation': 'cancelShift',
      'shiftId': shiftId,
      'reason': reason.trim(),
    });
    if (result != null && mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        CoverageNavigation.feedback(
          context,
          content: Text('Scheduled shift canceled. History preserved.'),
        ),
      );
  }

  Future<void> _generateInvite() async {
    final role = await showDialog<String>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: const Text('Invite coworker'),
          content: const SingleChildScrollView(
            child: Text(
              'Choose the workplace role. Manager invites grant scheduling and approval access. Invites expire in seven days and can be used once.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 'employee'),
              child: const Text('Employee'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 'manager'),
              child: const Text('Manager'),
            ),
          ],
        ),
      ),
    );
    if (role == null || !mounted) return;
    final r = await _call({'operation': 'invite', 'role': role});
    if (r == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: Text('$role invite'),
          content: SingleChildScrollView(
            child: SelectableText(
              'Share privately with the intended coworker:\n\n${r['code']}\n\nSingle use. Expires in seven days.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptManagerInvite() async {
    String code = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: const Text('Become a workplace manager'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ask a manager of your workplace for a manager invite, then enter its code. Your profile job title does not change your access.',
                ),
                TextField(
                  maxLines: 1,
                  autocorrect: false,
                  onChanged: (v) => code = v,
                  decoration: const InputDecoration(
                    labelText: 'Manager invite code',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Accept invite'),
            ),
          ],
        ),
      ),
    );
    if (accepted != true || !mounted) return;
    final result = await _call({'operation': 'joinWorkplace', 'code': code});
    if (result != null && mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        CoverageNavigation.feedback(
          context,
          content: Text(
            result['role'] == 'manager'
                ? 'Manager access granted. You can now assign shifts, invite coworkers, and review approvals.'
                : 'This was an employee invite. Ask your manager for a manager invite.',
          ),
        ),
      );
  }

  Future<void> _assign(String workplace) async {
    // The dialog owns a stable operation ID, including retries after connection loss.
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => CoverageNavigation.themed(
        c,
        (_) => _AssignmentDialog(workplace: workplace),
      ),
    );
  }
}

/// One presentation for next-up, schedule, history and the details dialog.
class _ShiftTile extends StatelessWidget {
  const _ShiftTile({required this.data, this.next = false, this.onDetails});
  final Map<String, dynamic> data;
  final bool next;
  final VoidCallback? onDetails;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), d = data;
    final start = d['startAt'], end = d['endAt'];
    final past = end is Timestamp && !end.toDate().isAfter(DateTime.now());
    final started =
        start is Timestamp && !start.toDate().isAfter(DateTime.now());
    final canceled = d['status'] == 'canceled';
    final status = canceled
        ? 'Canceled'
        : d['activeRequestId'] != null
            ? 'Coverage pending'
            : past
                ? 'Past · attendance not recorded'
                : started
                    ? 'In progress'
                    : 'Scheduled';
    final brand = FlutterFlowTheme.of(context);
    final color = canceled
        ? brand.error
        : d['activeRequestId'] != null
            ? brand.warning
            : brand.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color:
          next ? theme.colorScheme.primaryContainer : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: next
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (next)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  started ? 'CURRENT SHIFT' : 'NEXT UP',
                  style: theme.textTheme.labelLarge,
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  canceled ? Icons.event_busy : Icons.calendar_today_outlined,
                  color: color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    CoverageNavigation.text(d['jobRole'], fallback: 'Shift'),
                    style: next
                        ? theme.textTheme.titleLarge
                        : theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: CoverageNavigation.statusForeground(context, color),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(CoverageNavigation.date(context, start)),
            Text('to ${CoverageNavigation.date(context, end)}'),
            const SizedBox(height: 8),
            Text(
              CoverageNavigation.duration(start, end),
              style: theme.textTheme.labelLarge,
            ),
            Text(
              '${d['lastCoverageRequestId'] != null ? 'Covering employee' : 'Assigned to'}: ${d['assigneeName'] ?? 'Employee'}',
            ),
            if (onDetails != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton(
                  onPressed: onDetails,
                  child: const Text('View shift details'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentDialog extends StatefulWidget {
  const _AssignmentDialog({required this.workplace});
  final String workplace;
  @override
  State<_AssignmentDialog> createState() => _AssignmentDialogState();
}

class _AssignmentDialogState extends State<_AssignmentDialog> {
  final _title = TextEditingController();
  final _id = FirebaseFirestore.instance.collection('shifts').doc().id;
  String? _employee, _error;
  DateTime? _start, _end;
  bool _saving = false;
  int _retry = 0;
  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    FocusScope.of(context).unfocus();
    final today = DateTime.now();
    final previous = start ? _start : _end;
    final chosen = (start ? _start : _end) ?? _start ?? today;
    final date = await showDatePicker(
      context: context,
      initialDate: chosen.isBefore(today) ? today : chosen,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: previous == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(previous),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            timePickerTheme: theme.timePickerTheme.copyWith(
              // Material's input mode has fixed-width hour/minute controls.
              // Preserve room for AM/PM and OK on 320px phones.
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width < 360 ? 4 : 24,
                vertical: 24,
              ),
              backgroundColor: theme.colorScheme.surface,
              hourMinuteTextStyle: theme.textTheme.headlineLarge?.copyWith(
                height: 1,
              ),
              dayPeriodTextStyle: theme.textTheme.labelLarge?.copyWith(
                height: 1,
              ),
              dayPeriodColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surface,
              ),
              dayPeriodTextColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (start) {
        _start = value;
      } else {
        _end = value;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_employee == null ||
        _title.text.trim().isEmpty ||
        _start == null ||
        _end == null ||
        !_end!.isAfter(_start!)) {
      setState(
        () => _error =
            'Choose a coworker, job title, and valid start and end dates.',
      );
      return;
    }
    if (!_start!.isAfter(DateTime.now())) {
      setState(() => _error = 'Choose a start date and time in the future.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await FirebaseFunctions.instance
          .httpsCallable('shiftCoverWorkplace')
          .call({
        'operation': 'assignShift',
        'id': _id,
        'assigneeUid': _employee,
        'jobRole': _title.text,
        'startAt': _start!.millisecondsSinceEpoch,
        'endAt': _end!.millisecondsSinceEpoch,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        CoverageNavigation.feedback(
          context,
          content: Text(
            'Shift assigned. It is now on the employee’s My Shifts screen.',
          ),
        ),
      );
      Navigator.pop(context);
    } on FirebaseFunctionsException catch (e) {
      if (mounted)
        setState(
          () => _error = e.message ?? 'Could not assign the shift. Retry.',
        );
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'The server did not confirm the shift. Check your connection and retry.',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dateTimeField({required bool start}) {
    final value = start ? _start : _end;
    final theme = Theme.of(context);
    final label = start ? 'Start' : 'End';
    return OutlinedButton(
      key: ValueKey(start ? 'assignment-start' : 'assignment-end'),
      onPressed: _saving ? null : () => _pick(start),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_outlined, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                if (value == null)
                  Text(
                    'Select date and time',
                    style: theme.textTheme.bodyMedium,
                  )
                else ...[
                  Text(
                    MaterialLocalizations.of(context).formatMediumDate(value),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    TimeOfDay.fromDateTime(value).format(context),
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          titleTextStyle: Theme.of(context).textTheme.titleLarge,
          title: const Text('Assign shift'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    key: ValueKey(_retry),
                    stream: FirebaseFirestore.instance
                        .collection('workplace_members')
                        .where('workplaceId', isEqualTo: widget.workplace)
                        .where('active', isEqualTo: true)
                        .snapshots(),
                    builder: (context, s) {
                      if (s.hasError)
                        return TextButton(
                          onPressed: () => setState(() => _retry++),
                          child: const Text('Could not load coworkers. Retry'),
                        );
                      if (!s.hasData) return const LinearProgressIndicator();
                      final docs = s.data!.docs;
                      return DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: docs.any((d) => d.id == _employee)
                            ? _employee
                            : null,
                        decoration:
                            const InputDecoration(labelText: 'Coworker'),
                        items: docs
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                  CoverageNavigation.text(
                                    d.data()['displayName'],
                                    fallback: 'Coworker',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) => setState(() => _employee = v),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _title,
                    enabled: !_saving,
                    maxLines: 1,
                    maxLength: 60,
                    decoration:
                        const InputDecoration(labelText: 'Shift job title'),
                  ),
                  const SizedBox(height: 16),
                  _dateTimeField(start: true),
                  const SizedBox(height: 16),
                  _dateTimeField(start: false),
                  const SizedBox(height: 16),
                  Text(
                    'Times use this device’s local timezone. Select the next date for an overnight shift.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: CoverageNavigation.materialTheme(context)
                            .colorScheme
                            .error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Assign shift'),
            ),
          ],
        ),
      );
}
