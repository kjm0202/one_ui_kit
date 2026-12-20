import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart'
    show DeviceGestureSettings, DragStartBehavior, PointerDeviceKind;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../overlays/one_ui_dialog.dart';
import 'spinner_layout.dart';

const _selectionColor = Color(0xFF7575FE);
const _calendarFadeIn = Cubic(1 / 3, 0, 2 / 3, 1 / 3);

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);
DateTime _offsetMonth(DateTime date, int offset) =>
    DateTime(date.year, date.month + offset);

/// An inclusive range of calendar dates. Times and time zones are discarded.
@immutable
class OneUiDateRange {
  /// Creates an inclusive range from the calendar parts of [start] and [end].
  /// Throws [ArgumentError] when the end precedes the start.
  OneUiDateRange({required DateTime start, required DateTime end})
    : start = _dateOnly(start),
      end = _dateOnly(end) {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError.value(end, 'end', 'Must be on or after start.');
    }
  }

  /// First day of the range as a local date at midnight.
  final DateTime start;

  /// Last day of the range as a local date at midnight. It may equal [start].
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is OneUiDateRange && start == other.start && end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// An inline One UI calendar for selecting one date.
///
/// [firstDate] and [lastDate] are inclusive. [initialDate] defaults to
/// [currentDate] (or today), clamped to the allowed dates. Time fields and
/// time zones are ignored when comparing dates and reporting a selection.
class OneUiDatePicker extends StatefulWidget {
  /// Creates an inline calendar for a single date. The bounds are inclusive
  /// and compared by calendar date. An explicit initial date must lie within
  /// them.
  OneUiDatePicker({
    super.key,
    required DateTime firstDate,
    required DateTime lastDate,
    DateTime? initialDate,
    DateTime? currentDate,
    this.locale,
    this.selectionColor = _selectionColor,
    this.onChanged,
  }) : _dates = _PickerDates(firstDate, lastDate, currentDate),
       _initialDate = initialDate == null ? null : _dateOnly(initialDate) {
    if (_initialDate case final date?) _dates.check(date, 'initialDate');
  }

  final _PickerDates _dates;
  final DateTime? _initialDate;

  /// Overrides the ambient locale. The built-in calendar labels are Korean
  /// for `ko` and English for other languages.
  final Locale? locale;

  /// Color of the selected day's highlight.
  final Color selectionColor;

  /// Reports the selected calendar day as a local date at midnight.
  final ValueChanged<DateTime>? onChanged;

  /// Earliest selectable calendar day, inclusive.
  DateTime get firstDate => _dates.first;

  /// Latest selectable calendar day, inclusive.
  DateTime get lastDate => _dates.last;

  /// Initially selected day. Defaults to [currentDate] clamped to the allowed
  /// range.
  DateTime get initialDate => _initialDate ?? _dates.clamp(_dates.today);

  /// Calendar day marked as today, using the device's local date when
  /// omitted.
  DateTime get currentDate => _dates.today;

  @override
  State<OneUiDatePicker> createState() => _OneUiDatePickerState();
}

class _OneUiDatePickerState extends State<OneUiDatePicker> {
  late DateTime _selected = widget.initialDate;

  @override
  void didUpdateWidget(covariant OneUiDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != oldWidget.initialDate) {
      _selected = widget.initialDate;
    } else {
      _selected = widget._dates.clamp(_selected);
    }
  }

  @override
  Widget build(BuildContext context) => _DateCalendar(
    dates: widget._dates,
    initialDate: widget.initialDate,
    start: _selected,
    locale: widget.locale,
    selectionColor: widget.selectionColor,
    onSelected: (date) {
      setState(() => _selected = date);
      widget.onChanged?.call(date);
    },
  );
}

/// An inline calendar that selects an inclusive date range in two taps.
///
/// The first tap starts a range, and the second tap completes it. Tapping
/// either endpoint first is supported. [onChanged] receives completed ranges.
class OneUiDateRangePicker extends StatefulWidget {
  /// Creates an inline calendar for an inclusive range. Both endpoints of
  /// [initialDateRange] must lie within the selectable bounds.
  OneUiDateRangePicker({
    super.key,
    required DateTime firstDate,
    required DateTime lastDate,
    this.initialDateRange,
    DateTime? currentDate,
    this.locale,
    this.selectionColor = _selectionColor,
    this.onChanged,
    this.onRangeStarted,
  }) : _dates = _PickerDates(firstDate, lastDate, currentDate) {
    if (initialDateRange case final range?) {
      _dates.check(range.start, 'initialDateRange.start');
      _dates.check(range.end, 'initialDateRange.end');
    }
  }

  final _PickerDates _dates;

  /// Range selected when the calendar opens. A null value starts without
  /// selected endpoints.
  final OneUiDateRange? initialDateRange;

  /// Overrides the ambient locale. The built-in calendar labels are Korean
  /// for `ko` and English for other languages.
  final Locale? locale;

  /// Tint for the range highlight and the selected endpoints.
  final Color selectionColor;

  /// Receives a complete range on the second date tap. Endpoints are ordered
  /// even when the first tap is on the later date.
  final ValueChanged<OneUiDateRange>? onChanged;

  /// Called when the first endpoint of a new range is selected.
  final VoidCallback? onRangeStarted;

  /// Earliest selectable calendar day, inclusive.
  DateTime get firstDate => _dates.first;

  /// Latest selectable calendar day, inclusive.
  DateTime get lastDate => _dates.last;

  /// Calendar day marked as today, using the device's local date when
  /// omitted.
  DateTime get currentDate => _dates.today;

  @override
  State<OneUiDateRangePicker> createState() => _OneUiDateRangePickerState();
}

class _OneUiDateRangePickerState extends State<OneUiDateRangePicker> {
  late DateTime? _start = widget.initialDateRange?.start;
  late DateTime? _end = widget.initialDateRange?.end;

  @override
  void didUpdateWidget(covariant OneUiDateRangePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDateRange != oldWidget.initialDateRange) {
      _start = widget.initialDateRange?.start;
      _end = widget.initialDateRange?.end;
    } else {
      if (_start case final start?) _start = widget._dates.clamp(start);
      if (_end case final end?) _end = widget._dates.clamp(end);
    }
  }

  void _select(DateTime date) {
    final start = _start;
    if (start == null || _end != null) {
      setState(() {
        _start = date;
        _end = null;
      });
      widget.onRangeStarted?.call();
      return;
    }
    final beforeStart = date.isBefore(start);
    final range = OneUiDateRange(
      start: beforeStart ? date : start,
      end: beforeStart ? start : date,
    );
    setState(() {
      _start = range.start;
      _end = range.end;
    });
    widget.onChanged?.call(range);
  }

  @override
  Widget build(BuildContext context) => _DateCalendar(
    dates: widget._dates,
    initialDate:
        widget.initialDateRange?.start ??
        widget._dates.clamp(widget._dates.today),
    start: _start,
    end: _end,
    range: true,
    locale: widget.locale,
    selectionColor: widget.selectionColor,
    onSelected: _select,
  );
}

/// Shows a bottom-aligned date picker and returns the confirmed calendar day.
///
/// The range from [firstDate] to [lastDate] is inclusive. Provide an
/// [initialDate] within the bounds or let the picker select [currentDate]
/// clamped to the bounds. Dismissing the picker returns null.
///
/// ```dart
/// Future<DateTime?> chooseDueDate(BuildContext context) {
///   final today = DateTime.now();
///   return showOneUiDatePicker(
///     context: context,
///     firstDate: today,
///     lastDate: DateTime(today.year + 1, today.month, today.day),
///     title: 'Due date',
///   );
/// }
/// ```
Future<DateTime?> showOneUiDatePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialDate,
  DateTime? currentDate,
  Locale? locale,
  Color selectionColor = _selectionColor,
  String? title,
  String? cancelLabel,
  String? confirmLabel,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final strings = _CalendarStrings.of(context, locale);
  late DateTime selected;
  final picker = OneUiDatePicker(
    firstDate: firstDate,
    lastDate: lastDate,
    initialDate: initialDate,
    currentDate: currentDate,
    locale: strings.locale,
    selectionColor: selectionColor,
    onChanged: (date) => selected = date,
  );
  selected = picker.initialDate;
  return showOneUiDialog<DateTime>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: strings.dismiss,
    useRootNavigator: useRootNavigator,
    builder: (context) => OneUiDialog(
      style: OneUiDialogStyle.datePicker,
      title: title,
      extraContent: picker,
      actions: [
        OneUiDialogAction(
          label: cancelLabel ?? strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        OneUiDialogAction(
          label: confirmLabel ?? strings.done,
          onPressed: () => Navigator.of(context).pop(selected),
        ),
      ],
    ),
  );
}

/// Shows a bottom-aligned picker for an inclusive range of calendar days.
///
/// The user can select the two ends in either order. Confirmation is enabled
/// only when the range has both endpoints. Dismissing the picker returns null.
Future<OneUiDateRange?> showOneUiDateRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  OneUiDateRange? initialDateRange,
  DateTime? currentDate,
  Locale? locale,
  Color selectionColor = _selectionColor,
  String? title,
  String? cancelLabel,
  String? confirmLabel,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final strings = _CalendarStrings.of(context, locale);
  var selected = initialDateRange;
  return showOneUiDialog<OneUiDateRange>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: strings.dismiss,
    useRootNavigator: useRootNavigator,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => OneUiDialog(
        style: OneUiDialogStyle.datePicker,
        title: title,
        extraContent: OneUiDateRangePicker(
          firstDate: firstDate,
          lastDate: lastDate,
          initialDateRange: initialDateRange,
          currentDate: currentDate,
          locale: strings.locale,
          selectionColor: selectionColor,
          onChanged: (range) => setState(() => selected = range),
          onRangeStarted: () => setState(() => selected = null),
        ),
        actions: [
          OneUiDialogAction(
            label: cancelLabel ?? strings.cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
          OneUiDialogAction(
            label: confirmLabel ?? strings.done,
            onPressed: selected == null
                ? null
                : () {
                    if (selected case final range?) {
                      Navigator.of(context).pop(range);
                    }
                  },
          ),
        ],
      ),
    ),
  );
}

class _PickerDates {
  _PickerDates(DateTime first, DateTime last, DateTime? today)
    : first = _dateOnly(first),
      last = _dateOnly(last),
      today = _dateOnly(today ?? DateTime.now()) {
    if (this.last.isBefore(this.first)) {
      throw ArgumentError.value(
        last,
        'lastDate',
        'Must be on or after firstDate.',
      );
    }
  }

  final DateTime first;
  final DateTime last;
  final DateTime today;

  bool contains(DateTime date) => !date.isBefore(first) && !date.isAfter(last);

  DateTime clamp(DateTime date) {
    if (date.isBefore(first)) return first;
    if (date.isAfter(last)) return last;
    return date;
  }

  void check(DateTime date, String name) {
    if (!contains(date)) {
      throw ArgumentError.value(
        date,
        name,
        'Must be within the allowed dates.',
      );
    }
  }
}

// The weekday label strip uses calendar_day_height. Each of the six
// date rows uses calendar_week_height, which differs in short landscape.
class _CalendarMetrics {
  const _CalendarMetrics({
    required this.header,
    required this.headerGap,
    required this.weekday,
    required this.gridGap,
    required this.week,
    required this.diameter,
  });

  static _CalendarMetrics of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final regular = size.shortestSide >= 360;
    if (size.width > size.height) {
      return regular
          ? const _CalendarMetrics(
              header: 32,
              headerGap: 9,
              weekday: 28,
              gridGap: 7,
              week: 28,
              diameter: 24,
            )
          : const _CalendarMetrics(
              header: 28,
              headerGap: 2,
              weekday: 24,
              gridGap: 0,
              week: 25,
              diameter: 22,
            );
    }
    return _CalendarMetrics(
      header: 36,
      headerGap: 10,
      weekday: 32,
      gridGap: regular ? 8 : 7,
      week: 32,
      diameter: !regular && size.shortestSide >= 220 ? 24 : 28,
    );
  }

  final double header, headerGap, weekday, gridGap, week, diameter;
  double get monthHeight => 6 * week;
  double get bodyHeight => weekday + gridGap + monthHeight;
}

class _DateCalendar extends StatefulWidget {
  const _DateCalendar({
    required this.dates,
    required this.initialDate,
    required this.start,
    required this.locale,
    required this.selectionColor,
    required this.onSelected,
    this.end,
    this.range = false,
  });

  final _PickerDates dates;
  final DateTime initialDate;
  final DateTime? start;
  final DateTime? end;
  final bool range;
  final Locale? locale;
  final Color selectionColor;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_DateCalendar> createState() => _DateCalendarState();
}

class _DateCalendarState extends State<_DateCalendar> {
  late DateTime _month = _monthOf(widget.initialDate);
  DateTime? _spinnerDate;
  int _spinnerSession = 0;
  late PageController _pages = _monthController();
  int? _requestedPage;
  bool _draggingMonth = false;
  int? _draggedPage;
  final _monthDrag = _MonthDrag();

  DateTime get _firstMonth => _monthOf(widget.dates.first);
  DateTime get _lastMonth => _monthOf(widget.dates.last);

  int _pageOf(DateTime date) =>
      (date.year - _firstMonth.year) * 12 + date.month - _firstMonth.month;

  PageController _monthController() =>
      PageController(initialPage: _pageOf(_month), keepPage: false);

  void _resetPages() {
    _requestedPage = null;
    _draggingMonth = false;
    _draggedPage = null;
    _monthDrag.reset();
    _pages.dispose();
    _pages = _monthController();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _DateCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousMonth = _month;
    if (widget.initialDate != oldWidget.initialDate) {
      _month = _monthOf(widget.initialDate);
      if (_spinnerDate != null) _spinnerDate = widget.initialDate;
    } else {
      _month = _monthOf(widget.dates.clamp(_month));
      if (_spinnerDate case final date?) {
        _spinnerDate = widget.dates.clamp(date);
      }
    }
    if (_month != previousMonth ||
        _firstMonth != _monthOf(oldWidget.dates.first)) {
      _resetPages();
    }
  }

  void _toggleSpinner() {
    setState(() {
      if (_spinnerDate != null) {
        _spinnerDate = null;
      } else {
        _spinnerDate = _initialSpinnerDate;
        _spinnerSession++;
      }
      _requestedPage = null;
      _draggingMonth = false;
      _draggedPage = null;
      if (_pages.hasClients) {
        _pages.jumpToPage(_pageOf(_month));
      } else {
        _resetPages();
      }
    });
  }

  DateTime get _initialSpinnerDate {
    final selected = widget.end ?? widget.start;
    return widget.dates.clamp(
      selected != null && _monthOf(selected) == _month ? selected : _month,
    );
  }

  void _changeSpinnerDate({int? year, int? month, int? day}) {
    final previous = _spinnerDate;
    if (previous == null) return;
    final newYear = year ?? previous.year;
    final newMonth = month ?? previous.month;
    final lastDay = DateTime(newYear, newMonth + 1, 0).day;
    final date = widget.dates.clamp(
      DateTime(newYear, newMonth, (day ?? previous.day).clamp(1, lastDay)),
    );
    if (date == previous) return;
    setState(() {
      _spinnerDate = date;
      _month = _monthOf(date);
    });
    if (!widget.range) widget.onSelected(date);
  }

  bool _canMove(int offset) =>
      offset < 0 ? _month.isAfter(_firstMonth) : _month.isBefore(_lastMonth);

  void _move(int offset) {
    if (!_canMove(offset)) return;
    setState(() => _month = _offsetMonth(_month, offset));
    final page = _pageOf(_month);
    _requestedPage = page;
    if (OneUiMotion.reduceMotionOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 200),
        curve: OneUiMotion.quinticDecelerate,
      );
    }
  }

  void _pageChanged(int page) {
    if (_spinnerDate != null) return;
    if (_draggingMonth) {
      _draggedPage = page;
      return;
    }
    if (_requestedPage != null && _requestedPage != page) return;
    _requestedPage = null;
    final month = _offsetMonth(_firstMonth, page);
    if (month != _month) setState(() => _month = month);
  }

  bool _handleMonthScroll(ScrollNotification notification, double? pagingSlop) {
    if (_spinnerDate != null || notification.depth != 0) return false;
    if (notification is ScrollEndNotification) _monthDrag.reset();
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      // Grabbing a moving page should immediately take over the motion.
      final page = _pages.page;
      final atRest = page != null && (page - page.round()).abs() < .0001;
      _monthDrag.reset(
        atRest && notification.dragDetails!.kind == PointerDeviceKind.touch
            ? pagingSlop
            : null,
      );
      if (_requestedPage != null) {
        _requestedPage = null;
        _pageChanged(_pages.page!.round());
      }
      _draggingMonth = true;
    } else if (_draggingMonth &&
        (notification is ScrollEndNotification ||
            notification is ScrollUpdateNotification &&
                notification.dragDetails == null)) {
      _draggingMonth = false;
      if (_draggedPage case final page?) _pageChanged(page);
      _draggedPage = null;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final strings = _CalendarStrings.of(context, widget.locale);
    final metrics = _CalendarMetrics.of(context);
    final spinnerDate = _spinnerDate;
    final spinnerSession = _spinnerSession;
    final spinning = spinnerDate != null;
    final heading = strings.monthHeading(_month);
    final toggleLabel = spinnerDate == null
        ? strings.showDateWheels
        : strings.showCalendar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (spinnerDate == null)
              _CalendarArrow(
                size: metrics.header,
                forward: false,
                label: strings.previousMonth,
                onTap: spinnerDate == null && _canMove(-1)
                    ? () => _move(-1)
                    : null,
              ),
            Expanded(
              child: Center(
                child: OneUiTappable(
                  semanticsLabel: '$heading, $toggleLabel',
                  pressScale: 1,
                  borderRadius: OneUiRadius.smBorder,
                  onTap: _toggleSpinner,
                  child: ExcludeSemantics(
                    child: SizedBox(
                      height: metrics.header,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(width: 8),
                          Flexible(
                            child: Transform.translate(
                              offset: const Offset(0, 1 / 3),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  heading,
                                  maxLines: 1,
                                  style: theme.textTheme.subheading.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w400,
                                    fontFamily: _calendarSystemFont(theme),
                                    color: _weekdayColor(theme, 1),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _CalendarCaret(
                            pointsUp: spinning,
                            color: _weekdayColor(theme, 1),
                          ),
                          const SizedBox(width: 2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (spinnerDate == null)
              _CalendarArrow(
                size: metrics.header,
                forward: true,
                label: strings.nextMonth,
                onTap: spinnerDate == null && _canMove(1)
                    ? () => _move(1)
                    : null,
              ),
          ],
        ),
        SizedBox(height: metrics.headerGap),
        AnimatedCrossFade(
          crossFadeState: spinning
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: OneUiMotion.resolveDuration(context, OneUiMotion.normal),
          firstCurve: _calendarFadeIn.flipped,
          secondCurve: _calendarFadeIn,
          firstChild: IgnorePointer(
            ignoring: spinning,
            child: ExcludeSemantics(
              excluding: spinning,
              child: _buildGrid(context, theme, strings, metrics),
            ),
          ),
          secondChild: IgnorePointer(
            ignoring: !spinning,
            child: ExcludeSemantics(
              excluding: !spinning,
              child: SizedBox(
                height: metrics.bodyHeight,
                child: Center(
                  child: _CalendarDateWheels(
                    key: ValueKey(spinnerSession),
                    date: spinnerDate ?? _initialSpinnerDate,
                    dates: widget.dates,
                    strings: strings,
                    onChanged: ({year, month, day}) {
                      // The outgoing wheel can tick before its replacement builds.
                      if (spinnerSession != _spinnerSession) return;
                      _changeSpinnerDate(year: year, month: month, day: day);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildGrid(
    BuildContext context,
    OneUiThemeData theme,
    _CalendarStrings strings,
    _CalendarMetrics metrics,
  ) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final halfCellPx = (constraints.maxWidth * ratio / 14).floor();
        final width = halfCellPx == 0
            ? constraints.maxWidth
            : halfCellPx * 14 / ratio;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: width,
                child: Row(
                  children: [
                    for (var column = 0; column < 7; column++)
                      Expanded(
                        child: SizedBox(
                          height: metrics.weekday,
                          child: Center(
                            child: Transform.translate(
                              // The seven Hangul labels share a quarter-pixel
                              // optical inset on the 3x Galaxy display.
                              offset:
                                  strings.isKorean &&
                                      _calendarSystemFont(theme) != null
                                  ? const Offset(1 / 12, 4 / 3)
                                  : const Offset(0, 4 / 3),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  strings.weekday(column),
                                  maxLines: 1,
                                  style: theme.textTheme.caption.copyWith(
                                    fontSize: 11,
                                    fontFamily: _calendarSystemFont(theme),
                                    color: column == 0 || column == 6
                                        ? _weekdayColor(theme, column)
                                        : theme.isDark
                                        ? _weekdayColor(
                                            theme,
                                            column,
                                          ).withValues(alpha: .78)
                                        : const Color(0xFF6D6D71),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: metrics.gridGap),
            SizedBox(
              height: metrics.monthHeight,
              child: _buildMonthPages(context, width, strings, metrics),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMonthPages(
    BuildContext context,
    double width,
    _CalendarStrings strings,
    _CalendarMetrics metrics,
  ) {
    final media = MediaQuery.of(context);
    final slop = defaultTargetPlatform == TargetPlatform.android
        ? media.gestureSettings.touchSlop
        : null;
    // On the S25 a horizontal page drag travels the input distance less
    // 16dp, twice the normal touch slop. Preserve the rest of the first move.
    final pagingSlop = slop == null ? null : slop * 2;
    final pages = PageView.builder(
      key: ObjectKey(_pages),
      controller: _pages,
      pageSnapping: false,
      dragStartBehavior: pagingSlop == null
          ? DragStartBehavior.start
          : DragStartBehavior.down,
      // Lay out the adjacent grid before its first frame. A full viewport
      // of cache would start building another month as soon as we move.
      allowImplicitScrolling: true,
      scrollCacheExtent: const ScrollCacheExtent.pixels(1),
      physics: _MonthPagePhysics(
        drag: _monthDrag,
        reduceMotion: OneUiMotion.reduceMotionOf(context),
      ),
      itemCount: _pageOf(_lastMonth) + 1,
      onPageChanged: _pageChanged,
      itemBuilder: (context, page) {
        final month = _offsetMonth(_firstMonth, page);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                for (var row = 0; row < 6; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: _buildCell(
                            month,
                            row * 7 + col,
                            col,
                            strings,
                            metrics,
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
    return NotificationListener<ScrollNotification>(
      onNotification: (event) => _handleMonthScroll(event, pagingSlop),
      child: MediaQuery(
        data: pagingSlop == null
            ? media
            : media.copyWith(
                gestureSettings: DeviceGestureSettings(touchSlop: pagingSlop),
              ),
        child: pages,
      ),
    );
  }

  Widget _buildCell(
    DateTime month,
    int index,
    int column,
    _CalendarStrings strings,
    _CalendarMetrics metrics,
  ) {
    final offset = month.weekday % 7;
    final date = DateTime(month.year, month.month, index - offset + 1);
    final adjacent = date.month != month.month;
    final available = widget.dates.contains(date);
    if (adjacent && !available) return SizedBox(height: metrics.week);
    final start = widget.start;
    final end = widget.end;
    final inRange =
        !adjacent &&
        start != null &&
        end != null &&
        !date.isBefore(start) &&
        !date.isAfter(end);
    return _DateCell(
      metrics: metrics,
      date: date,
      label: strings.fullDate(date),
      column: column,
      enabled: available && !adjacent,
      adjacent: adjacent,
      today: !adjacent && date == widget.dates.today,
      selected: !adjacent && (date == start || date == end),
      selectionColor: widget.selectionColor,
      inRange: inRange,
      fillsStart:
          inRange && column != 0 && date.day != 1 && date.isAfter(start),
      fillsEnd:
          inRange &&
          column != 6 &&
          date.isBefore(end) &&
          DateTime(date.year, date.month, date.day + 1).month == date.month,
      onTap: () => widget.onSelected(date),
    );
  }
}

// Count the distance from pointer down once, including direction reversals.
// A move that first crosses the threshold may contain several samples.
class _MonthDrag {
  double _slop = 0;
  double _distance = 0;

  bool get pending => _slop > 0;

  void reset([double? slop]) {
    _slop = slop ?? 0;
    _distance = 0;
  }

  double adjust(double offset) {
    if (!pending) return offset;
    _distance += offset;
    if (_distance.abs() <= _slop) return 0;
    final beyondSlop = _distance - _distance.sign * _slop;
    reset();
    return beyondSlop;
  }
}

// Even a slow deliberate 36 dp swipe advances the calendar by a month.
class _MonthPagePhysics extends PageScrollPhysics {
  const _MonthPagePhysics({
    super.parent,
    required this.reduceMotion,
    required this.drag,
  });

  final bool reduceMotion;
  final _MonthDrag drag;

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(position, drag.adjust(offset));

  @override
  _MonthPagePhysics applyTo(ScrollPhysics? ancestor) => _MonthPagePhysics(
    parent: buildParent(ancestor),
    reduceMotion: reduceMotion,
    drag: drag,
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    if (position is! ScrollPosition ||
        position.outOfRange ||
        position.viewportDimension <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }
    final width = position.viewportDimension;
    final page = position.pixels / width;
    final speed = drag.pending ? 0.0 : velocity.abs();
    final flinging = speed > tolerance.velocity;
    final targetPage = flinging
        ? (page + velocity.sign / 2).roundToDouble()
        : switch (position.userScrollDirection) {
            ScrollDirection.reverse when (page - page.floor()) * width >= 36 =>
              page.ceilToDouble(),
            ScrollDirection.forward when (page.ceil() - page) * width >= 36 =>
              page.floorToDouble(),
            _ => page.roundToDouble(),
          };
    final target = (targetPage * width).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final distance = (target - position.pixels).abs();
    if (distance < tolerance.distance) return null;
    final fraction = math.min(1, distance / width);
    final flingLength = width / 2 * (1 + math.sin((fraction - .5) * .471));
    final seconds = reduceMotion
        ? .001
        : flinging
        ? math.min(.6, 4 * flingLength / speed)
        : .1 * (1 + fraction);
    return _MonthSettle(position.pixels, target, seconds);
  }
}

class _MonthSettle extends Simulation {
  _MonthSettle(this.start, this.end, this.seconds);

  final double start, end, seconds;

  // Recover up to 8 ms of the observed fling delay without moving the
  // release point. Short snaps (up to 200 ms) keep their original timing.
  double get _lead => math.max(0.0, seconds - .2) * .02;

  double _progress(double time) =>
      ((time + _lead * (1 - math.exp(-time / .016))) / seconds).clamp(0.0, 1.0);

  @override
  double x(double time) =>
      start +
      (end - start) * OneUiMotion.quinticDecelerate.transform(_progress(time));

  @override
  double dx(double time) {
    final rest = 1 - _progress(time);
    final rate = 1 + _lead / .016 * math.exp(-time / .016);
    return 5 * rest * rest * rest * rest * (end - start) * rate / seconds;
  }

  @override
  bool isDone(double time) => time >= seconds;
}

Color _weekdayColor(OneUiThemeData theme, int weekday) => switch (weekday) {
  0 => theme.isDark ? const Color(0xFFF56962) : const Color(0xFFD93E36),
  6 => theme.isDark ? const Color(0xFF598FFF) : const Color(0xFF2E65D4),
  _ => theme.isDark ? const Color(0xFFCCCCCE) : const Color(0xFF4D4D52),
};

String? _calendarSystemFont(OneUiThemeData theme) =>
    theme.fontFamily == OneUiTypography.defaultFontFamily ? 'sec' : null;

class _CalendarArrow extends StatelessWidget {
  const _CalendarArrow({
    required this.size,
    required this.forward,
    required this.label,
    required this.onTap,
  });

  // sesl_date_picker_next and sesl_date_picker_prev share an 8 × 14 dp frame.
  static const next = OneUiIconData(
    name: 'Calendar next',
    fillEvenOdd: true,
    viewBoxWidth: 8,
    viewBoxHeight: 14,
    paths: [
      'M1.03,1.293'
          'C0.593,1.735 0.597,2.447 1.039,2.884'
          'L4.934,6.733'
          'C5.082,6.88 5.082,7.12 4.934,7.267'
          'L1.039,11.116'
          'C0.597,11.553 0.593,12.265 1.03,12.707'
          'C1.467,13.149 2.179,13.153 2.621,12.716'
          'L6.515,8.867'
          'C7.555,7.839 7.555,6.161 6.515,5.133'
          'L2.621,1.284'
          'C2.179,0.847 1.467,0.851 1.03,1.293'
          'Z',
    ],
    matchTextDirection: true,
  );
  static const previous = OneUiIconData(
    name: 'Calendar prev',
    fillEvenOdd: true,
    viewBoxWidth: 8,
    viewBoxHeight: 14,
    paths: [
      'M6.97,1.293'
          'C7.407,1.735 7.403,2.447 6.961,2.884'
          'L3.066,6.733'
          'C2.918,6.88 2.918,7.12 3.066,7.267'
          'L6.961,11.116'
          'C7.403,11.553 7.407,12.265 6.97,12.707'
          'C6.533,13.149 5.821,13.153 5.379,12.716'
          'L1.485,8.867'
          'C0.445,7.839 0.445,6.16 1.485,5.133'
          'L5.379,1.284'
          'C5.821,0.847 6.533,0.851 6.97,1.293'
          'Z',
    ],
    matchTextDirection: true,
  );
  final double size;
  final bool forward;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = _weekdayColor(OneUiTheme.of(context), 1);
    return OneUiTappable(
      semanticsLabel: label,
      pressScale: 1,
      borderRadius: OneUiRadius.pillBorder,
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: SizedBox(
            width: 8,
            height: 14,
            child: OneUiIcon(
              forward ? next : previous,
              color: onTap == null ? color.withValues(alpha: .4) : color,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.metrics,
    required this.date,
    required this.label,
    required this.column,
    required this.enabled,
    required this.adjacent,
    required this.today,
    required this.selected,
    required this.selectionColor,
    required this.inRange,
    required this.fillsStart,
    required this.fillsEnd,
    required this.onTap,
  });

  final _CalendarMetrics metrics;
  final DateTime date;
  final String label;
  final int column;
  final bool enabled;
  final bool adjacent;
  final bool today;
  final bool selected;
  final Color selectionColor;
  final bool inRange;
  final bool fillsStart;
  final bool fillsEnd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final weekdayColor = _weekdayColor(theme, column);
    final color = selected
        ? const Color(0xFFFCFCFF)
        : adjacent
        ? weekdayColor.withValues(alpha: .40)
        : !enabled
        ? weekdayColor.withValues(alpha: theme.isDark ? .2 : .10)
        : weekdayColor;
    final rangeColor = selectionColor.withValues(
      alpha: theme.isDark ? .26 : .14,
    );
    return OneUiTappable(
      onTap: enabled ? onTap : null,
      semanticsLabel: label,
      semanticsSelected: selected || inRange,
      borderRadius: OneUiRadius.pillBorder,
      pressScale: 1,
      child: ExcludeSemantics(
        child: SizedBox(
          height: metrics.week,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (fillsStart || fillsEnd)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: metrics.diameter,
                        child: fillsStart
                            ? ColoredBox(color: rangeColor)
                            : null,
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: metrics.diameter,
                        child: fillsEnd ? ColoredBox(color: rangeColor) : null,
                      ),
                    ),
                  ],
                ),
              // S25 centers both circles half a pixel above the row midpoint
              // at 3x. The today stroke straddles the selection perimeter.
              Transform.translate(
                offset: const Offset(0, -1 / 6),
                child: Container(
                  width: metrics.diameter,
                  height: metrics.diameter,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? selectionColor : null,
                    border: today && !selected
                        ? Border.all(
                            color: _weekdayColor(theme, 1),
                            strokeAlign: BorderSide.strokeAlignCenter,
                          )
                        : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${date.day}',
                      style: theme.textTheme.body.copyWith(
                        color: color,
                        fontSize: 15,
                        fontFamily: _calendarSystemFont(theme),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarCaret extends StatelessWidget {
  const _CalendarCaret({required this.pointsUp, required this.color});
  final bool pointsUp;
  final Color color;
  static const caret = OneUiIconData(
    name: 'Calendar header_spinner',
    fillEvenOdd: true,
    viewBoxWidth: 22,
    viewBoxHeight: 24,
    paths: [
      'M10.545,14.59'
          'L6.811,9.572'
          'C6.532,9.198 6.799,8.667 7.265,8.667'
          'L14.734,8.667'
          'C15.201,8.667 15.468,9.198 15.189,9.572'
          'L11.455,14.59'
          'C11.228,14.895 10.772,14.895 10.545,14.59',
    ],
  );
  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: pointsUp ? -.5 : 0,
    duration: OneUiMotion.resolveDuration(
      context,
      const Duration(milliseconds: 350),
    ),
    curve: const Cubic(.22, .25, 0, 1),
    child: SizedBox(
      width: 22,
      height: 24,
      child: OneUiIcon(caret, color: color),
    ),
  );
}

class _CalendarDateWheels extends StatelessWidget {
  const _CalendarDateWheels({
    super.key,
    required this.date,
    required this.dates,
    required this.strings,
    required this.onChanged,
  });

  final DateTime date;
  final _PickerDates dates;
  final _CalendarStrings strings;
  final void Function({int? year, int? month, int? day}) onChanged;

  @override
  Widget build(BuildContext context) {
    final sameFirstYear = date.year == dates.first.year;
    final sameLastYear = date.year == dates.last.year;
    final sameFirstMonth = sameFirstYear && date.month == dates.first.month;
    final sameLastMonth = sameLastYear && date.month == dates.last.month;
    // SESL distinguishes unit-bearing dates from bare numerals.
    final width = MediaQuery.sizeOf(context).width;
    final double fontSize = strings.isKorean
        ? (width >= 320 ? 24 : 19)
        : (width >= 260 ? 28 : 22);
    final year = _DateWheel(
      fontSize: fontSize,
      field: strings.year,
      start: dates.first.year,
      end: dates.last.year,
      value: date.year,
      itemLabel: strings.yearLabel,
      onChanged: (value) => onChanged(year: value),
    );
    final month = _DateWheel(
      fontSize: fontSize,
      field: strings.month,
      start: sameFirstYear ? dates.first.month : 1,
      end: sameLastYear ? dates.last.month : 12,
      value: date.month,
      itemLabel: strings.wheelMonth,
      onChanged: (value) => onChanged(month: value),
    );
    final day = _DateWheel(
      fontSize: fontSize,
      field: strings.day,
      start: sameFirstMonth ? dates.first.day : 1,
      end: sameLastMonth
          ? dates.last.day
          : DateTime(date.year, date.month + 1, 0).day,
      value: date.day,
      itemLabel: strings.dayLabel,
      onChanged: (value) => onChanged(day: value),
    );
    // The calendar excludes the 15dp margins on both sides. The
    // spinner weights in sesl_date_picker_spinner include those margins.
    final yearFirst = strings.isKorean;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth + 30;
        final density = MediaQuery.devicePixelRatioOf(context);
        final wheels = yearFirst ? [year, month, day] : [month, day, year];
        final shares = spinnerShares(
          (width * density).round(),
          yearFirst ? const [11, 28, 28, 25, 8] : const [8, 28, 25, 28, 11],
        );
        return Padding(
          padding: EdgeInsetsDirectional.only(
            start: math.max(0, shares.first / density - 15),
            end: math.max(0, shares.last / density - 15),
          ),
          child: Row(
            children: [
              for (final (i, wheel) in wheels.indexed)
                Expanded(flex: shares[i + 1], child: wheel),
            ],
          ),
        );
      },
    );
  }
}

class _DateWheel extends StatefulWidget {
  const _DateWheel({
    required this.fontSize,
    required this.field,
    required this.start,
    required this.end,
    required this.value,
    required this.itemLabel,
    required this.onChanged,
  });

  final double fontSize;
  final String field;
  final int start;
  final int end;
  final int value;
  final String Function(int) itemLabel;
  final ValueChanged<int> onChanged;

  @override
  State<_DateWheel> createState() => _DateWheelState();
}

class _DateWheelState extends State<_DateWheel> {
  final _focus = FocusNode();
  late final _controller = FixedExtentScrollController(
    initialItem: widget.value - widget.start,
    keepScrollOffset: false,
  );
  bool _syncing = false;

  @override
  void didUpdateWidget(covariant _DateWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start == widget.start && oldWidget.value == widget.value) {
      return;
    }
    final index = widget.value - widget.start;
    if (!_controller.hasClients || _controller.selectedItem == index) return;
    _syncing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_controller.hasClients) {
        _controller.jumpToItem(widget.value - widget.start);
      }
      _syncing = false;
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  VoidCallback? _step(int delta) {
    final value = widget.value + delta;
    if (value < widget.start || value > widget.end) return null;
    return () => widget.onChanged(value);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => _step(-1),
      LogicalKeyboardKey.arrowDown => _step(1),
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    step();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final style = theme.textTheme.subheading.copyWith(
      fontFamily: _calendarSystemFont(theme),
      fontSize: widget.fontSize,
    );
    final spinnerHeight = MediaQuery.sizeOf(context).shortestSide >= 360
        ? 164.0
        : 144.0;
    final increase = _step(1);
    final decrease = _step(-1);
    return Semantics(
      label: widget.field,
      value: widget.itemLabel(widget.value),
      increasedValue: increase == null
          ? null
          : widget.itemLabel(widget.value + 1),
      decreasedValue: decrease == null
          ? null
          : widget.itemLabel(widget.value - 1),
      onIncrease: increase,
      onDecrease: decrease,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _handleKey,
        child: ExcludeSemantics(
          child: SizedBox(
            height: spinnerHeight,
            child: NotificationListener<ScrollStartNotification>(
              onNotification: (notification) {
                if (notification.depth == 0 &&
                    notification.dragDetails != null) {
                  _focus.requestFocus();
                }
                return false;
              },
              child: ListWheelScrollView.useDelegate(
                controller: _controller,
                itemExtent: spinnerHeight / 3,
                diameterRatio: 30,
                perspective: .00001,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (index) {
                  final value = widget.start + index;
                  if (!_syncing &&
                      value != widget.value &&
                      value <= widget.end) {
                    widget.onChanged(value);
                  }
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: widget.end - widget.start + 1,
                  builder: (context, index) {
                    final value = widget.start + index;
                    final selected = value == widget.value;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _focus.requestFocus();
                        if (selected) return;
                        if (OneUiMotion.reduceMotionOf(context)) {
                          _controller.jumpToItem(index);
                        } else {
                          _controller.animateToItem(
                            index,
                            duration: OneUiMotion.normal,
                            curve: OneUiMotion.standard,
                          );
                        }
                      },
                      child: Center(
                        child: Transform.translate(
                          offset: const Offset(0, .8),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.itemLabel(value),
                              style: style.copyWith(
                                color: selected
                                    ? theme.isDark
                                          ? theme.colorScheme.onSurface
                                          : OneUiColors.darkBackground
                                    : theme.colorScheme.onSurface.withValues(
                                        alpha: .2,
                                      ),
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarStrings {
  const _CalendarStrings(this.locale);

  static _CalendarStrings of(BuildContext context, Locale? locale) =>
      _CalendarStrings(
        locale ?? Localizations.maybeLocaleOf(context) ?? const Locale('en'),
      );

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];
  static const _koWeekdays = ['일', '월', '화', '수', '목', '금', '토'];

  final Locale locale;
  bool get isKorean => locale.languageCode == 'ko';

  String get done => isKorean ? '완료' : 'Done';
  String get cancel => isKorean ? '취소' : 'Cancel';
  String get dismiss => isKorean ? '날짜 선택 닫기' : 'Dismiss date picker';
  String get previousMonth => isKorean ? '이전 달' : 'Previous month';
  String get nextMonth => isKorean ? '다음 달' : 'Next month';
  String get showDateWheels => isKorean ? '날짜 조절 열기' : 'Show date wheels';
  String get showCalendar => isKorean ? '달력 열기' : 'Show calendar';
  String get year => isKorean ? '연도' : 'Year';
  String get month => isKorean ? '월' : 'Month';
  String get day => isKorean ? '일' : 'Day';

  String weekday(int index) =>
      isKorean ? _koWeekdays[index] : _weekdays[index].substring(0, 3);

  String monthHeading(DateTime date) => isKorean
      ? '${date.year}년 ${date.month}월'
      : '${_months[date.month - 1]} ${date.year}';

  String fullDate(DateTime date) {
    final weekday = date.weekday % 7;
    if (isKorean) {
      return '${monthHeading(date)} ${date.day}일 ${_koWeekdays[weekday]}요일';
    }
    return '${_weekdays[weekday]}, ${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String yearLabel(int year) => isKorean ? '$year년' : '$year';

  String wheelMonth(int month) => isKorean
      ? '${month.toString().padLeft(2, '0')}월'
      : _months[month - 1].substring(0, 3);

  String dayLabel(int day) =>
      isKorean ? '${day.toString().padLeft(2, '0')}일' : '$day';
}
