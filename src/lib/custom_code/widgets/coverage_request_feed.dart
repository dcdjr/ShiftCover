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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

import '/flutter_flow/flutter_flow_theme.dart';

class CoverageRequestFeed extends StatefulWidget {
  const CoverageRequestFeed({
    super.key,
    this.width,
    this.height,
    this.mode = 'open',
    this.requestId,
  });
  final double? width, height;
  final String mode;
  // Set when the page is opened from a notification; otherwise the
  // requestId query parameter is used.
  final String? requestId;
  @override
  State<CoverageRequestFeed> createState() => _CoverageRequestFeedState();
}

class _CoverageRequestFeedState extends State<CoverageRequestFeed>
    with CoverageAvailabilityClock<CoverageRequestFeed> {
  final Set<String> _busy = {};
  int _retry = 0;
  void _message(String text, {String? requestId}) {
    if (mounted)
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(CoverageNavigation.feedback(
          context,
          content: Text(text),
          duration: Duration(seconds: requestId == null ? 4 : 8),
          action: requestId == null
              ? null
              : SnackBarAction(
                  label: 'View status',
                  onPressed: () {
                    if (mounted)
                      context.pushNamed('RequestStatus',
                          queryParameters: {'requestId': requestId});
                  },
                ),
        ));
  }

  Future<void> _transition(
    DocumentReference<Map<String, dynamic>> ref,
    String status,
  ) async {
    if (_busy.contains(ref.id)) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _message('Please sign in again.');
      return;
    }
    setState(() => _busy.add(ref.id));
    try {
      await FirebaseFunctions.instance
          .httpsCallable('shiftCoverWorkplace')
          .call({
        'operation': {
          'pending_approval': 'claim',
          'approved': 'approve',
          'rejected': 'reject',
          'withdrawn': 'withdraw',
        }[status],
        'requestId': ref.id,
      });
      _message(
        status == 'withdrawn'
            ? 'Request withdrawn. Your assignment is unchanged; you can post a new request before the shift starts.'
            : status == 'pending_approval'
                ? 'Shift claimed. Pending manager approval.'
                : status == 'approved'
                    ? 'Coverage approved.'
                    : 'Coverage rejected. The original employee remains responsible.',
        requestId: status == 'pending_approval' ? ref.id : null,
      );
    } on FirebaseFunctionsException catch (e) {
      _message(CoverageNavigation.functionError(e));
    } on StateError catch (e) {
      _message(e.message);
    } on FirebaseException catch (e) {
      _message(
        e.code == 'permission-denied'
            ? 'This request is no longer available or you do not have permission. Refresh and try again.'
            : 'The change was not confirmed. Check your connection and retry.',
      );
    } catch (_) {
      _message('The change could not be completed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy.remove(ref.id));
    }
  }

  Future<void> _withdraw(DocumentReference<Map<String, dynamic>> ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => CoverageNavigation.themed(
        c,
        (c) => AlertDialog(
          title: const Text('Withdraw coverage request?'),
          content: const SingleChildScrollView(
            child: Text(
              'You will remain assigned to this shift. You can request coverage again before it starts.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep request'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Withdraw request'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) await _transition(ref, 'withdrawn');
  }

  Widget _notice(String message,
          {bool retry = false, String? action, String route = 'MyShifts'}) =>
      Center(
        child: SingleChildScrollView(
            child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (action != null)
                TextButton(
                    onPressed: () => context.goNamed(route),
                    child: Text(action)),
              if (retry)
                TextButton(
                  onPressed: () => setState(() {
                    _retry++;
                  }),
                  child: const Text('Retry'),
                ),
            ],
          ),
        )),
      );

  @override
  Widget build(BuildContext context) => CoverageNavigation.themed(
      context, (context) => CoverageNavigation.content(_build(context)));

  Widget _build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _notice('Sign in to view coverage requests.');
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey('member-$_retry'),
        stream: FirebaseFirestore.instance
            .collection('workplace_members')
            .doc(uid)
            .snapshots(),
        builder: (context, s) {
          if (s.hasError)
            return _notice(
                'Could not verify workplace access. Retry to restore access to your requests and approvals.',
                retry: true,
                action: 'Go to My Shifts');
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          final member = s.data!.data();
          if (member == null || member['active'] != true)
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Create or join a workplace to continue.'),
                  TextButton(
                    onPressed: () => context.goNamed('MyShifts'),
                    child: const Text('Workplace setup'),
                  ),
                ],
              ),
            );
          if (!CoverageNavigation.validMembership(member))
            return _notice(
              'Your workplace connection is incomplete. Contact your manager.',
              action: 'Go to My Shifts',
            );
          if (widget.mode == 'manager' && member['role'] != 'manager')
            return _notice(
                'Active manager access for this workplace is required.',
                action: 'Go to My Shifts');
          return _feed(uid, member['workplaceId'] as String,
              member['role'] == 'manager');
        },
      ),
    );
  }

  Widget _feed(String uid, String workplace, bool manager) {
    final requests = FirebaseFirestore.instance.collection('coverage_requests');
    String? routeRequestId() {
      try {
        return GoRouterState.of(context).uri.queryParameters['requestId'];
      } catch (_) {
        return null;
      }
    }

    final id = widget.mode == 'status'
        ? ((widget.requestId ?? '').isNotEmpty
            ? widget.requestId
            : routeRequestId())
        : null;
    if (id != null && id.isNotEmpty) {
      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey('detail-$id-$_retry'),
        stream: requests.doc(id).snapshots(),
        builder: (context, s) {
          if (s.hasError)
            return _notice(
              'Could not load this request. Check your connection and access.',
              retry: true,
            );
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          if (!s.data!.exists || s.data!.data()?['workplaceId'] != workplace)
            return _notice('This request no longer exists.');
          final request = s.data!;
          final start = request.data()?['startAt'];
          refreshAt([if (start is Timestamp) start.toDate()]);
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [_card(request, uid, detail: true, manager: manager)],
          );
        },
      );
    }
    Query<Map<String, dynamic>> query = requests.where(
      'workplaceId',
      isEqualTo: workplace,
    );
    if (widget.mode == 'open' || widget.mode == 'manager') {
      query = query.where(
        'status',
        isEqualTo: widget.mode == 'open' ? 'open' : 'pending_approval',
      );
    } else {
      query = requests.where(
        Filter.and(
          Filter('workplaceId', isEqualTo: workplace),
          Filter.or(
            Filter('requesterUid', isEqualTo: uid),
            Filter('claimedByUid', isEqualTo: uid),
          ),
        ),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      key: ValueKey('${widget.mode}-$_retry'),
      stream: query.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, s) {
        if (s.hasError)
          return _notice(
            'Could not load requests. Check your connection and try again.',
            retry: true,
          );
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        refreshAt(s.data!.docs
            .map((doc) => doc.data()['startAt'])
            .whereType<Timestamp>()
            .map((start) => start.toDate()));
        final docs = s.data!.docs.where((doc) {
          if (widget.mode != 'open') return true;
          final start = doc.data()['startAt'];
          return start is Timestamp && start.toDate().isAfter(DateTime.now());
        }).toList();
        if (docs.isEmpty)
          return _notice(
            widget.mode == 'open'
                ? 'No upcoming open requests. Check your schedule or return later.'
                : widget.mode == 'manager'
                    ? 'No requests awaiting approval.'
                    : 'You have not posted or claimed any requests yet.',
            action: widget.mode == 'status'
                ? 'Browse open shifts'
                : 'Go to My Shifts',
            route: widget.mode == 'status' ? 'OpenShifts' : 'MyShifts',
          );
        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _card(docs[i], uid, manager: manager),
        );
      },
    );
  }

  Widget _card(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String uid, {
    bool detail = false,
    bool manager = false,
  }) {
    final d = doc.data()!;
    final theme = FlutterFlowTheme.of(context);
    final local = MaterialLocalizations.of(context);
    String date(dynamic value) {
      if (value is! Timestamp) return 'Awaiting confirmation';
      final t = value.toDate();
      return '${local.formatMediumDate(t)} · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(t))}';
    }

    final status = d['status'] as String? ?? 'open';
    final started = d['startAt'] is! Timestamp ||
        !(d['startAt'] as Timestamp).toDate().isAfter(DateTime.now());
    final unavailable =
        started && (status == 'open' || status == 'pending_approval');
    final label = unavailable
        ? (status == 'pending_approval' ? 'Expired · needs review' : 'Expired')
        : {
              'open': 'Open',
              'pending_approval': 'Pending approval',
              'approved': 'Approved',
              'rejected': 'Rejected',
              'withdrawn': 'Withdrawn',
            }[status] ??
            status;
    final busy = _busy.contains(doc.id);
    final own = d['requesterUid'] == uid;
    final canClaim =
        status == 'open' && !own && widget.mode != 'manager' && !unavailable;
    final canWithdraw =
        own && status == 'open' && d['claimedByUid'] == null && !unavailable;
    final responsible =
        status == 'approved' ? d['claimedByName'] : d['requesterName'];
    final responsibleUid =
        status == 'approved' ? d['claimedByUid'] : d['requesterUid'];
    final statusColor = unavailable || status == 'withdrawn'
        ? theme.secondaryText
        : status == 'rejected'
            ? CoverageNavigation.materialTheme(context).colorScheme.error
            : status == 'approved'
                ? theme.success
                : status == 'pending_approval'
                    ? theme.warning
                    : theme.primary;
    return Card(
      color: theme.secondaryBackground,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.alternate),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  d['jobRole'] as String? ?? 'Shift',
                  style: theme.titleMedium,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    label,
                    style: theme.labelMedium.copyWith(
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Requested by ${d['requesterName'] ?? 'Employee'}${own ? ' (you)' : ''}',
              style: theme.bodyMedium,
            ),
            const SizedBox(height: 6),
            Text(
              '${date(d['startAt'])}\nto ${date(d['endAt'])}',
              style: theme.bodyMedium,
            ),
            if (unavailable)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  status == 'pending_approval'
                      ? 'This shift can no longer be approved. A manager can reject this claim to close it. The original employee remains responsible.'
                      : 'This shift can no longer be claimed. The original employee remains responsible.',
                  style: theme.bodyMedium,
                ),
              ),
            if (status == 'withdrawn')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Request withdrawn. The original assignment is unchanged.\n${date(d['withdrawnAt'])}',
                  style: theme.bodyMedium,
                ),
              ),
            if ((d['note'] as String? ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(d['note'], style: theme.bodyMedium),
              ),
            if (d['claimedByUid'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${status == 'approved' ? 'Covering employee' : 'Claimed by'}: ${d['claimedByName']}${d['claimedByUid'] == uid ? ' (you)' : ''}',
                  style: theme.bodyMedium,
                ),
              ),
            if (d['reviewedByUid'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '$label by ${d['reviewedByName'] ?? d['reviewedByUid']}\n${date(d['reviewedAt'])}',
                  style: theme.bodyMedium,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Assigned employee${status == 'approved' ? ' after approval' : ''}: $responsible${responsibleUid == uid ? ' (you)' : ''}',
                style: theme.bodyMedium,
              ),
            ),
            if (status == 'pending_approval' && !unavailable)
              Text(
                'The original employee remains responsible until approval. If this claim needs to be undone, ask your workplace manager to reject it.',
                style: theme.labelMedium,
              ),
            if (status == 'rejected')
              Text(
                'Coverage was not approved. The original employee remains responsible.',
                style: theme.labelMedium,
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canWithdraw)
                  OutlinedButton(
                    onPressed: busy ? null : () => _withdraw(doc.reference),
                    child: Text(busy ? 'Saving...' : 'Withdraw request'),
                  ),
                if (canClaim)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _transition(doc.reference, 'pending_approval'),
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primary,
                    ),
                    child: Text(busy ? 'Claiming...' : 'Claim shift'),
                  ),
                if (manager &&
                    (widget.mode == 'manager' || detail) &&
                    status == 'pending_approval') ...[
                  if (!unavailable)
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => _transition(doc.reference, 'approved'),
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                      ),
                      child: Text(busy ? 'Saving...' : 'Approve'),
                    ),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => _transition(doc.reference, 'rejected'),
                    child: Text(busy ? 'Saving...' : 'Reject'),
                  ),
                ],
                if (!detail)
                  TextButton(
                    onPressed: () => context.pushNamed(
                      'RequestStatus',
                      queryParameters: {'requestId': doc.id},
                    ),
                    child: Text(widget.mode == 'manager'
                        ? 'Review details'
                        : 'View status'),
                  ),
                if (detail && manager)
                  TextButton(
                    onPressed: () => context.goNamed('ManagerApprovals'),
                    child: const Text('Back to Approvals'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
