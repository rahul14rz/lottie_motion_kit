import 'package:flutter/widgets.dart';

/// Where a step sits in a [MotionLabels.stepperStep] or
/// [MotionLabels.timelineStep] announcement.
enum MotionStepState { done, current, upcoming }

/// The kit's built-in screen reader labels and tooltips, in English by default.
///
/// Translate them with a [MotionLabelsScope]. Text that a widget takes as a
/// parameter, such as `semanticLabel` or a button label, is set on the widget.
@immutable
class MotionLabels {
  const MotionLabels({
    this.backToTop = 'Back to top',
    this.chart = 'Chart',
    this.chartSummary = _chartSummary,
    this.close = 'Close',
    this.closeSearch = 'Close search',
    this.complete = 'Complete',
    this.darkMode = 'Dark mode',
    this.delete = 'Delete',
    this.delivered = 'delivered',
    this.dismissMenu = 'Dismiss menu',
    this.dismissReactions = 'Dismiss reactions',
    this.hidePassword = 'Hide password',
    this.loading = 'Loading',
    this.loadingMore = 'Loading more',
    this.page = _page,
    this.pause = 'Pause',
    this.pinProgress = _pinProgress,
    this.play = 'Play',
    this.rating = 'Rating',
    this.ratingValue = _ratingValue,
    this.read = 'read',
    this.recordVoiceNote = 'Record voice note',
    this.refreshing = 'Refreshing',
    this.secondsLeft = _secondsLeft,
    this.sending = 'sending',
    this.sent = 'sent',
    this.showActions = 'Show actions',
    this.showPassword = 'Show password',
    this.stepperStep = _stepperStep,
    this.stopRecording = 'Stop recording',
    this.timeLeft = 'Time left',
    this.timelineStep = _timelineStep,
    this.typing = 'Typing',
    this.voiceNote = 'Voice note',
    this.wrongPin = 'Wrong PIN',
  });

  final String backToTop, chart, close, closeSearch, complete, darkMode, delete, dismissMenu, dismissReactions;
  final String hidePassword, loading, loadingMore, pause, play, rating, recordVoiceNote, refreshing, showActions;
  final String showPassword, stopRecording, timeLeft, typing, voiceNote, wrongPin;

  /// Delivery states of a chat message.
  final String sending, sent, delivered, read;

  final String Function(int points, String latest) chartSummary;

  /// Onboarding position, both counted from 1.
  final String Function(int page, int count) page;
  final String Function(int entered, int length) pinProgress;
  final String Function(int value, int count) ratingValue;
  final String Function(int seconds) secondsLeft;

  /// [number] counts from 1.
  final String Function(String title, int number, int count, MotionStepState state) stepperStep;
  final String Function(String title, MotionStepState state) timelineStep;

  static String _chartSummary(int points, String latest) => 'Chart, $points points, latest $latest';
  static String _page(int page, int count) => 'Page $page of $count';
  static String _pinProgress(int entered, int length) => '$entered of $length digits entered';
  static String _ratingValue(int value, int count) => '$value of $count';
  static String _secondsLeft(int seconds) => '$seconds seconds';

  static String _stepperStep(String title, int number, int count, MotionStepState state) {
    final suffix = switch (state) {
      MotionStepState.done => ', done',
      MotionStepState.current => ', current',
      MotionStepState.upcoming => '',
    };
    return '$title, step $number of $count$suffix';
  }

  static String _timelineStep(String title, MotionStepState state) => switch (state) {
    MotionStepState.done => '$title, done',
    MotionStepState.current => '$title, in progress',
    MotionStepState.upcoming => title,
  };

  /// The nearest [MotionLabelsScope]'s labels, or the English defaults.
  static MotionLabels of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MotionLabelsScope>()?.labels ?? const MotionLabels();
}

/// Sets the [MotionLabels] for every Motion Kit widget below it. Put it in
/// `MaterialApp.builder` so that menus and other routes see it too.
class MotionLabelsScope extends InheritedWidget {
  const MotionLabelsScope({super.key, required this.labels, required super.child});

  final MotionLabels labels;

  @override
  bool updateShouldNotify(MotionLabelsScope oldWidget) => labels != oldWidget.labels;
}
