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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';

import '/flutter_flow/flutter_flow_theme.dart';

class CoverageNavigation extends StatefulWidget {
  static Color statusForeground(BuildContext context, Color status) =>
      Color.alphaBlend(
        FlutterFlowTheme.of(context).primaryText.withValues(alpha: .2),
        status,
      );

  // FlutterFlow places this app's tabs in the body rather than Scaffold's
  // bottomNavigationBar. Fixed snackbars otherwise cover the navigation.
  static SnackBar feedback(
    BuildContext context, {
    required Widget content,
    Duration duration = const Duration(seconds: 4),
    SnackBarAction? action,
    Color? backgroundColor,
    bool aboveNavigation = true,
  }) {
    final media = MediaQuery.of(context);
    final theme = FlutterFlowTheme.of(context);
    final labelSize = theme.labelSmall.fontSize ?? 12;
    final clearance = (56 +
            media.textScaler.scale(labelSize) * 2 +
            media.viewPadding.bottom +
            12)
        .clamp(0.0, media.size.height * .35)
        .toDouble();
    return SnackBar(
      content: DefaultTextStyle.merge(
        style: theme.bodyMedium.copyWith(color: theme.primaryBackground),
        child: content,
      ),
      duration: duration,
      action: action == null
          ? null
          : SnackBarAction(
              label: action.label,
              onPressed: action.onPressed,
              textColor: theme.primaryBackground,
            ),
      backgroundColor: backgroundColor ?? theme.primaryText,
      behavior: SnackBarBehavior.floating,
      showCloseIcon: true,
      closeIconColor: theme.primaryBackground,
      margin: EdgeInsets.fromLTRB(16, 0, 16, aboveNavigation ? clearance : 12),
    );
  }

  static String functionError(
    FirebaseFunctionsException error,
  ) =>
      switch (error.code) {
        'unauthenticated' =>
          'Your session has expired. Sign in again to continue.',
        'internal' ||
        'unknown' =>
          'The server could not complete the change. Try again or contact your manager.',
        'unavailable' ||
        'deadline-exceeded' =>
          'The server did not confirm the change. Check your connection and retry.',
        _ => error.message ?? 'The change was not confirmed. Please try again.',
      };
  static String text(dynamic value, {String fallback = 'Not recorded'}) =>
      value is String && value.trim().isNotEmpty ? value : fallback;

  static bool validMembership(Map<String, dynamic>? member) =>
      member != null &&
      member['active'] == true &&
      member['workplaceId'] is String &&
      (member['workplaceId'] as String).isNotEmpty &&
      ['employee', 'manager'].contains(member['role']);

  static Widget historyTabs({
    required bool history,
    required ValueChanged<bool> onChanged,
    String currentLabel = 'Upcoming',
    String historyLabel = 'History',
  }) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ChoiceChip(
            label: Text(currentLabel),
            selected: !history,
            onSelected: (_) => onChanged(false),
          ),
          ChoiceChip(
            label: Text(historyLabel),
            selected: history,
            onSelected: (_) => onChanged(true),
          ),
        ],
      );
  static String date(BuildContext context, dynamic value) {
    if (value is! Timestamp) return 'Time not recorded';
    final date = value.toDate();
    return '${MaterialLocalizations.of(context).formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
  }

  static String duration(dynamic start, dynamic end) {
    if (start is! Timestamp || end is! Timestamp)
      return 'Duration not recorded';
    final minutes = end.toDate().difference(start.toDate()).inMinutes;
    if (minutes <= 0) return 'Check shift times';
    return '${minutes ~/ 60}h${minutes % 60 == 0 ? '' : ' ${minutes % 60}m'}';
  }

  // Match FlutterFlow's active palette for controls, dialogs, and cards.
  static ThemeData materialTheme(BuildContext context) {
    final t = FlutterFlowTheme.of(context);
    final brightness = ThemeData.estimateBrightnessForColor(
      t.primaryBackground,
    );
    final scheme = ColorScheme.fromSeed(
      seedColor: t.primary,
      brightness: brightness,
      primary: t.primary,
      onPrimary: t.onPrimary,
      secondary: t.primary,
      onSecondary: t.onPrimary,
      surface: t.secondaryBackground,
      onSurface: t.primaryText,
      error: t.error,
      onError: t.onError,
      primaryContainer: Color.alphaBlend(
        t.primaryContainer,
        t.secondaryBackground,
      ),
      onPrimaryContainer: t.primaryText,
      outline: t.alternate,
      outlineVariant: t.alternate.withValues(alpha: 0.35),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: t.secondaryText),
    );
    return ThemeData(useMaterial3: true, brightness: brightness).copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: t.primaryBackground,
      canvasColor: t.secondaryBackground,
      textTheme: Theme.of(context)
          .textTheme
          .apply(
            fontFamily: t.bodyMedium.fontFamily,
            bodyColor: t.primaryText,
            displayColor: t.primaryText,
          )
          .copyWith(
            titleMedium: t.titleMedium,
            titleLarge: t.titleLarge.copyWith(fontWeight: FontWeight.w700),
            headlineSmall: t.headlineSmall,
            bodyMedium: t.bodyMedium,
            bodySmall: t.bodySmall,
            labelLarge: t.labelLarge,
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.secondaryBackground,
        labelStyle: t.bodyMedium.copyWith(color: t.secondaryText),
        hintStyle: t.bodySmall.copyWith(color: t.secondaryText),
        errorStyle: t.bodySmall.copyWith(color: scheme.error),
        contentPadding: const EdgeInsets.all(16),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: t.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          backgroundColor: t.primary,
          foregroundColor: t.onPrimary,
          textStyle: t.bodyMedium,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: t.primary,
          textStyle: t.bodyMedium,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: BorderSide(color: t.secondaryText),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: t.primary,
        ),
      ),
    );
  }

  static Widget themed(BuildContext context, WidgetBuilder builder) => Theme(
        data: materialTheme(context),
        child: Builder(builder: builder),
      );

  static Widget content(Widget child, {double maxWidth = 720}) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );

  const CoverageNavigation({
    super.key,
    this.width,
    this.height,
    this.activeTab = '',
  });
  final double? width, height;
  final String activeTab;
  @override
  State<CoverageNavigation> createState() => _CoverageNavigationState();
}

class _CoverageNavigationState extends State<CoverageNavigation> {
  bool _requestNavigating = false;
  int _membershipRetry = 0;
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey(_membershipRetry),
        stream: FirebaseAuth.instance.currentUser == null
            ? null
            : FirebaseFirestore.instance
                .collection('workplace_members')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .snapshots(),
        builder: (context, s) {
          final theme = FlutterFlowTheme.of(context);
          final loading = FirebaseAuth.instance.currentUser != null &&
              !s.hasError &&
              !s.hasData;
          final manager = !s.hasError &&
              s.hasData &&
              CoverageNavigation.validMembership(s.data!.data()) &&
              s.data!.data()?['role'] == 'manager';
          final routes = [
            'MyShifts',
            'OpenShifts',
            'RequestCoverage',
            if (manager) 'ManagerApprovals',
            'Profile',
          ];
          final labels = [
            'My Shifts',
            'Open Shifts',
            'Request',
            if (manager) 'Approvals',
            'Profile',
          ];
          final icons = [
            Icons.calendar_today,
            Icons.swap_horiz,
            Icons.add_circle_outline,
            if (manager) Icons.fact_check_outlined,
            Icons.person_outline,
          ];
          final aliases = {
            'HomePage': 'MyShifts',
            'home': 'MyShifts',
            'availability': 'OpenShifts',
            'open_shifts': 'OpenShifts',
            'my_shifts': 'MyShifts',
            'approvals': 'ManagerApprovals',
            'profile': 'Profile',
            'request': 'RequestCoverage',
            'requests': 'MyShifts',
          };
          final selected = aliases[widget.activeTab] ?? widget.activeTab;
          return Container(
            color: theme.secondaryBackground,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading) ...[
                    LinearProgressIndicator(color: theme.primary),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Checking workplace access...',
                        style: theme.labelMedium,
                      ),
                    ),
                  ],
                  if (s.hasError)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Could not verify workplace access. Approvals is hidden until access is verified.',
                            style: theme.bodySmall,
                          ),
                          TextButton(
                            onPressed: () => setState(() => _membershipRetry++),
                            style: TextButton.styleFrom(
                              foregroundColor: theme.primary,
                            ),
                            child: const Text('Retry access'),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < routes.length; i++)
                        Expanded(
                          child: Semantics(
                            selected: selected == routes[i],
                            button: true,
                            child: InkWell(
                              onTap: () {
                                if (GoRouterState.of(context).name == routes[i])
                                  return;
                                if (routes[i] == 'RequestCoverage') {
                                  if (_requestNavigating) return;
                                  _requestNavigating = true;
                                }
                                if (routes[i] == 'RequestCoverage') {
                                  context.pushNamed(routes[i]).whenComplete(() {
                                    _requestNavigating = false;
                                  });
                                } else {
                                  context.goNamed(routes[i]);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 2,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icons[i],
                                      size: 22,
                                      color: selected == routes[i]
                                          ? theme.primary
                                          : theme.secondaryText,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      labels[i],
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: theme.labelSmall.copyWith(
                                        color: selected == routes[i]
                                            ? theme.primary
                                            : theme.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
}

/// Rebuild at the next visible start/end boundary without polling Firestore.
/// Background timers fire when the app resumes; the server is authoritative.
mixin CoverageAvailabilityClock<T extends StatefulWidget> on State<T> {
  Timer? _boundaryTimer;
  DateTime? _boundary;

  void refreshAt(Iterable<DateTime> times) {
    final now = DateTime.now();
    DateTime? next;
    for (final time in times) {
      if (time.isAfter(now) && (next == null || time.isBefore(next)))
        next = time;
    }
    if (next == _boundary) return;
    _boundaryTimer?.cancel();
    _boundary = next;
    if (next != null) {
      final delay = next.difference(now) + const Duration(milliseconds: 50);
      _boundaryTimer = Timer(
        delay > const Duration(days: 1) ? const Duration(days: 1) : delay,
        () {
          _boundary = null;
          if (mounted) setState(() {});
        },
      );
    }
  }

  @override
  void dispose() {
    _boundaryTimer?.cancel();
    super.dispose();
  }
}
