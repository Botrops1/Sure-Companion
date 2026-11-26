import 'dart:collection';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// The ONLY way the app writes diagnostics (CLAUDE.md "Logging and privacy").
///
/// Design: there is deliberately **no free-text message parameter**. A log
/// entry can only hold an event code, an HTTP method, a path *template*, a
/// status code, a count, a duration and an exception *type name*. So amounts,
/// names, notes, keys, addresses and HTTP bodies cannot be logged by accident:
/// there is nowhere to put them.

/// What happened. Add new codes here (one per kind of event), never messages.
enum LogEvent {
  appStart,
  uiError,
  platformError,
  httpResponse,
  httpFailure,
  syncStart,
  syncDone,
  keyStored,
  keyRemoved,
  keyRejected,
  signedIn,
  loginRefreshed,
  loginRefreshFailed,
  familyMismatch,

  /// The server showed a certificate the app does not trust (plan 9.2). The
  /// fingerprint is never logged.
  certificateRefused,
  certificateTrusted,
  storageError,
  databaseReset,
  databaseError,
  legacySettingsImported,
  accountsStored,
  categoriesStored,
  entrySaved,
  entrySent,
  entryNotSent,
  entryUnknown,
  entryNeedsAttention,
  entryRetried,
  entryEdited,
  entrySplit,
  entryDeleted,
  entryResolved,
  transactionsStored,
  budgetsStored,
  tagsStored,
  merchantsStored,
  merchantCreated,
  tagCreated,
  usageSeeded,
  appLocked,
  appUnlocked,
  unlockFailed,
  lockUnavailable,
  lockEnabled,
  lockDisabled,
  lockGraceChanged,
  lockSettingUnreadable,
  diagnosticsCopied,

  // The background check (issue #17). Counts go in `count`; nothing else.
  backgroundEnabled,
  backgroundDisabled,
  backgroundCheckStart,
  backgroundCheckSkipped,
  backgroundCheckDone,
  backgroundAlertShown,
  backgroundAlertCleared,
  notificationPermissionDenied,

  // Payment notifications and drafts (decision Q25). Counts go in `count`;
  // never a package name, text, amount or merchant.
  notificationReaderEnabled,
  notificationReaderDisabled,
  notificationCapturesImported,
  notificationCapturesDropped,
  draftSaved,
  draftDeleted,
}

enum LogHttpMethod { get, post, patch, put, delete }

/// One sanitised log line.
@immutable
class LogEntry {
  const LogEntry({
    required this.time,
    required this.event,
    this.method,
    this.pathTemplate,
    this.statusCode,
    this.count,
    this.durationMs,
    this.errorType,
  });

  final DateTime time;
  final LogEvent event;
  final LogHttpMethod? method;

  /// Always a template such as `/transactions/:id`, never a real path.
  final String? pathTemplate;
  final int? statusCode;
  final int? count;
  final int? durationMs;

  /// Only the runtime type name of an exception, never its message.
  final String? errorType;

  /// One line of plain text, safe to share in a bug report.
  String format() {
    final parts = <String>[
      time.toUtc().toIso8601String(),
      event.name,
      if (method != null) method!.name.toUpperCase(),
      ?pathTemplate,
      if (statusCode != null) 'status=$statusCode',
      if (count != null) 'count=$count',
      if (durationMs != null) 'ms=$durationMs',
      if (errorType != null) 'error=$errorType',
    ];
    return parts.join(' ');
  }

  @override
  String toString() => format();
}

/// Keeps the most recent entries in memory (for "Copy diagnostics", M9).
/// Nothing is sent anywhere. Since issue #22 a `DiagnosticsPersister` can save
/// them to the encrypted database in batches: the logger only hands over the
/// entries not yet saved ([takeUnsaved]) and takes older ones back ([restore]).
class SafeLogger {
  SafeLogger({this.capacity = 200, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// The app-wide logger.
  static final SafeLogger instance = SafeLogger();

  final int capacity;
  final DateTime Function() _clock;
  final Queue<LogEntry> _entries = Queue<LogEntry>();
  final List<LogEntry> _unsaved = <LogEntry>[];

  /// Called after every new entry (never with data beyond the entry itself).
  /// The persister uses it to schedule a batched write. Must be cheap.
  void Function()? onEntry;

  /// Matches `/transactions/:id`, `/family_settings`. Rejects anything with
  /// digits, dashes, dots, `?`, spaces or upper case, which is what real ids,
  /// query strings, hosts and names look like.
  static final RegExp _templatePattern = RegExp(r'^(/(:[a-z_]+|[a-z_]+))+$');
  static final RegExp _typeNamePattern = RegExp(
    r'^[A-Za-z_][A-Za-z0-9_]{0,59}$',
  );

  /// Shown instead of a value that does not look like a template / type name,
  /// so a mistake is visible in diagnostics but leaks nothing.
  static const String invalidPlaceholder = '<invalid>';

  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);

  void log(
    LogEvent event, {
    LogHttpMethod? method,
    String? pathTemplate,
    int? statusCode,
    int? count,
    Duration? duration,
    Object? error,
  }) {
    final entry = LogEntry(
      time: _clock(),
      event: event,
      method: method,
      pathTemplate: pathTemplate == null
          ? null
          : (_templatePattern.hasMatch(pathTemplate)
                ? pathTemplate
                : invalidPlaceholder),
      statusCode: (statusCode != null && statusCode >= 100 && statusCode <= 599)
          ? statusCode
          : null,
      count: count,
      durationMs: duration?.inMilliseconds,
      errorType: error == null ? null : _safeTypeName(error),
    );
    _entries.addLast(entry);
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
    _unsaved.add(entry);
    if (_unsaved.length > capacity) _unsaved.removeRange(0, 1);
    if (kDebugMode) {
      // The sanitised line only. Never the original error or message.
      developer.log(entry.format(), name: 'sure_companion');
    }
    onEntry?.call();
  }

  /// The entries not yet saved, oldest first. They count as handed over; give
  /// them back with [requeue] if saving failed.
  List<LogEntry> takeUnsaved() {
    final taken = List<LogEntry>.of(_unsaved);
    _unsaved.clear();
    return taken;
  }

  /// Puts entries back that could not be saved (they stay in front of newer ones).
  void requeue(List<LogEntry> entries) {
    _unsaved.insertAll(0, entries);
    while (_unsaved.length > capacity) {
      _unsaved.removeAt(0);
    }
  }

  /// Entries from an earlier run of the app (already saved). They go in front
  /// of what this run has logged so far; the newest [capacity] are kept in all.
  void restore(List<LogEntry> older) {
    final merged = <LogEntry>[...older, ..._entries];
    final start = merged.length > capacity ? merged.length - capacity : 0;
    _entries
      ..clear()
      ..addAll(merged.sublist(start));
  }

  static String _safeTypeName(Object error) {
    final name = error.runtimeType.toString();
    return _typeNamePattern.hasMatch(name) ? name : invalidPlaceholder;
  }

  void clear() {
    _entries.clear();
    _unsaved.clear();
  }
}

/// Sends Flutter and platform errors to the safe logger, with the exception
/// *type* only. The default handlers print the full message to the console,
/// and messages can contain data (for example the text that failed to parse).
void installSafeErrorHandlers(SafeLogger logger) {
  FlutterError.onError = (FlutterErrorDetails details) {
    logger.log(LogEvent.uiError, error: details.exception);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logger.log(LogEvent.platformError, error: error);
    return true;
  };
}
