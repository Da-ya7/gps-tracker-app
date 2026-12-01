import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/trackline_components.dart';
import '../application/gps_history_map_data.dart';
import '../application/journey_playback_controller.dart';
import '../application/vehicle_history_provider.dart';
import '../data/gps_history_record.dart';
import '../data/history_time_range.dart';

class GpsHistoryScreen extends ConsumerStatefulWidget {
  const GpsHistoryScreen({
    super.key,
    this.tileProvider,
  });

  final TileProvider? tileProvider;

  @override
  ConsumerState<GpsHistoryScreen> createState() => _GpsHistoryScreenState();
}

class _GpsHistoryScreenState extends ConsumerState<GpsHistoryScreen> {
  late DateTime _from;
  late DateTime _to;
  String? _rangeError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _from = _to.subtract(const Duration(hours: 1));
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(vehicleHistoryProvider);
    final localizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: TrackLineAppBar(
        leading: TrackLineBackButton(
          tooltip: 'Back to dashboard',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/session');
            }
          },
        ),
        title: 'GPS history',
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                TrackLineCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.liveTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.date_range_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Choose a time range',
                            style: textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _DateTimeSelector(
                        label: 'Start',
                        value: _from,
                        localizations: localizations,
                        onSelectDate: () => _selectDate(isStart: true),
                        onSelectTime: () => _selectTime(isStart: true),
                      ),
                      const SizedBox(height: 6),
                      _DateTimeSelector(
                        label: 'End',
                        value: _to,
                        localizations: localizations,
                        onSelectDate: () => _selectDate(isStart: false),
                        onSelectTime: () => _selectTime(isStart: false),
                      ),
                      if (_rangeError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _rangeError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: history.isLoading || _rangeError != null
                              ? null
                              : _loadHistory,
                          icon: const Icon(Icons.search_rounded, size: 19),
                          label: const Text('Load history'),
                        ),
                      ),
                    ],
                  ),
                ),
                if (history.isLoading) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: const LinearProgressIndicator(minHeight: 4),
                  ),
                ],
                if (history.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  _HistoryError(
                    message: history.errorMessage!,
                    onRetry: history.from == null ? null : _retry,
                  ),
                ],
                if (history.hasLoaded &&
                    history.records.isEmpty &&
                    history.errorMessage == null) ...[
                  const SizedBox(height: 12),
                  _EmptyHistory(
                    hasPreviousPage: history.hasPreviousPage,
                    pageNumber: history.pageNumber,
                    isLoading: history.isLoading,
                    onPreviousPage: _previousPage,
                  ),
                ],
                if (history.records.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TrackLineCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const TrackLineBeaconDot(
                          color: AppColors.primary,
                          size: 7,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${history.records.length} GPS '
                            '${history.records.length == 1 ? 'record' : 'records'} · '
                            'Page ${history.pageNumber}',
                            style: AppTheme.telemetryStyle(fontSize: 13.5),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Previous history page',
                          onPressed:
                              history.isLoading || !history.hasPreviousPage
                                  ? null
                                  : _previousPage,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceContainerLow,
                            fixedSize: const Size(36, 36),
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Next history page',
                          onPressed: history.isLoading || !history.hasNextPage
                              ? null
                              : _nextPage,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceContainerLow,
                            fixedSize: const Size(36, 36),
                          ),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _HistoryJourney(
                    key: ObjectKey(history.records),
                    records: history.records,
                    tileProvider: widget.tileProvider,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate({required bool isStart}) async {
    final current = isStart ? _from : _to;
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (selectedDate == null || !mounted) return;

    final candidate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      current.hour,
      current.minute,
    );
    _applyRangeValue(isStart: isStart, candidate: candidate);
  }

  Future<void> _selectTime({required bool isStart}) async {
    final current = isStart ? _from : _to;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (selectedTime == null || !mounted) return;

    final candidate = DateTime(
      current.year,
      current.month,
      current.day,
      selectedTime.hour,
      selectedTime.minute,
    );
    _applyRangeValue(isStart: isStart, candidate: candidate);
  }

  void _applyRangeValue({
    required bool isStart,
    required DateTime candidate,
  }) {
    final proposedFrom = isStart ? candidate : _from;
    final proposedTo = isStart ? _to : candidate;
    final error = validateHistoryTimeRange(proposedFrom, proposedTo);
    setState(() {
      _rangeError = error;
      if (error == null) {
        if (isStart) {
          _from = candidate;
        } else {
          _to = candidate;
        }
      }
    });
  }

  void _loadHistory() {
    unawaited(
      ref.read(vehicleHistoryProvider.notifier).loadRange(_from, _to),
    );
  }

  void _retry() {
    unawaited(ref.read(vehicleHistoryProvider.notifier).retry());
  }

  void _nextPage() {
    unawaited(ref.read(vehicleHistoryProvider.notifier).loadNextPage());
  }

  void _previousPage() {
    unawaited(ref.read(vehicleHistoryProvider.notifier).loadPreviousPage());
  }
}

class _DateTimeSelector extends StatelessWidget {
  const _DateTimeSelector({
    required this.label,
    required this.value,
    required this.localizations,
    required this.onSelectDate,
    required this.onSelectTime,
  });

  final String label;
  final DateTime value;
  final MaterialLocalizations localizations;
  final VoidCallback onSelectDate;
  final VoidCallback onSelectTime;

  @override
  Widget build(BuildContext context) {
    final localTime = value.toLocal();
    return TrackLineInsetPanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: OutlinedButton.icon(
              onPressed: onSelectDate,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                textStyle: AppTheme.telemetryStyle(fontSize: 12),
              ),
              icon: const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              label: Text(
                localizations.formatMediumDate(localTime),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: OutlinedButton.icon(
              onPressed: onSelectTime,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                textStyle: AppTheme.telemetryStyle(fontSize: 12),
              ),
              icon: const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.secondary,
              ),
              label: Text(
                localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return TrackLineErrorBanner(
      message: message,
      onRetry: onRetry,
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({
    required this.hasPreviousPage,
    required this.pageNumber,
    required this.isLoading,
    required this.onPreviousPage,
  });

  final bool hasPreviousPage;
  final int pageNumber;
  final bool isLoading;
  final VoidCallback onPreviousPage;

  @override
  Widget build(BuildContext context) {
    return TrackLineCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surfaceContainerLow,
            child: Icon(
              Icons.route_outlined,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasPreviousPage
                ? 'No records on page $pageNumber.'
                : 'No GPS history was found for this time range.',
            textAlign: TextAlign.center,
          ),
          if (hasPreviousPage) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: isLoading ? null : onPreviousPage,
              icon: const Icon(Icons.chevron_left_rounded),
              label: const Text('Previous page'),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryJourney extends StatefulWidget {
  const _HistoryJourney({
    required this.records,
    required this.tileProvider,
    super.key,
  });

  final List<GpsHistoryRecord> records;
  final TileProvider? tileProvider;

  @override
  State<_HistoryJourney> createState() => _HistoryJourneyState();
}

class _HistoryJourneyState extends State<_HistoryJourney> {
  late final GpsHistoryMapData _mapData =
      GpsHistoryMapData.fromRecords(widget.records);
  late final JourneyPlaybackController _playback = JourneyPlaybackController(
    pointCount: _mapData.points.length,
  );
  late final TileProvider _tileProvider =
      widget.tileProvider ?? NetworkTileProvider();

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_mapData.points.isEmpty) {
      return const TrackLineCard(
        padding: EdgeInsets.all(20),
        child: Text('This history page has no valid coordinates to map.'),
      );
    }

    final locations =
        _mapData.points.map((point) => point.location).toList(growable: false);
    final hasDistinctLocations =
        locations.length > 1 && locations.any((point) => point != locations[0]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PlaybackControls(
          records: _mapData.points.map((point) => point.record).toList(
                growable: false,
              ),
          playback: _playback,
        ),
        const SizedBox(height: 12),
        TrackLineCard(
          borderRadius: 20,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: SizedBox(
              height: 360,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: _mapData.points.first.location,
                  initialZoom: 14,
                  initialCameraFit: hasDistinctLocations
                      ? CameraFit.coordinates(
                          coordinates: locations,
                          padding: const EdgeInsets.all(48),
                          maxZoom: 16,
                        )
                      : null,
                  minZoom: 2,
                  maxZoom: 19,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.gps_tracker_app',
                    maxZoom: 19,
                    tileProvider: _tileProvider,
                  ),
                  if (_mapData.polylinePoints.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _mapData.polylinePoints,
                          color: AppColors.secondaryContainer,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: _mapData.points
                        .map(
                          (point) => _buildHistoryMarker(
                            point,
                            _mapData.points.length,
                          ),
                        )
                        .toList(growable: false),
                  ),
                  AnimatedBuilder(
                    animation: _playback,
                    builder: (context, child) {
                      final point = _mapData.points[_playback.currentIndex];
                      return MarkerLayer(
                        markers: [
                          Marker(
                            key: const ValueKey('history-playback-marker'),
                            point: point.location,
                            width: 52,
                            height: 52,
                            child: Tooltip(
                              message: 'Journey playback position',
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer
                                          .withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x4000694D),
                                          blurRadius: 8,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SimpleAttributionWidget(
                    source: Text('OpenStreetMap contributors'),
                    alignment: Alignment.bottomRight,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TrackLineCard(
          padding: EdgeInsets.zero,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.timeline_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              title: Text(
                'Recorded GPS points (${widget.records.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              children: [
                SizedBox(
                  height: 240,
                  child: ListView.separated(
                    itemCount: widget.records.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final record = widget.records[index];
                      return TrackLineInsetPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceContainer,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${index + 1}',
                                style: AppTheme.telemetryStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _formatTimestamp(context, record.timestamp),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${record.latitude.toStringAsFixed(6)}, '
                                    '${record.longitude.toStringAsFixed(6)}'
                                    ' · ${record.speed.toStringAsFixed(1)} km/h',
                                    style: AppTheme.telemetryStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Marker _buildHistoryMarker(GpsHistoryMapPoint point, int count) {
    final isStart = point.sequence == 1;
    final isEnd = point.sequence == count && count > 1;
    final color = isStart
        ? AppColors.primary
        : isEnd
            ? AppColors.inverseSurface
            : AppColors.secondary;
    return Marker(
      point: point.location,
      width: 34,
      height: 34,
      child: Tooltip(
        message: isStart
            ? 'First historical point'
            : isEnd
                ? 'Last historical point'
                : 'GPS point ${point.sequence}',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26101828),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Center(
            child: isStart || isEnd
                ? Icon(
                    isStart ? Icons.trip_origin_rounded : Icons.flag_rounded,
                    color: Colors.white,
                    size: 16,
                  )
                : Text(
                    '${point.sequence}',
                    style: AppTheme.telemetryStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({
    required this.records,
    required this.playback,
  });

  final List<GpsHistoryRecord> records;
  final JourneyPlaybackController playback;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: playback,
      builder: (context, child) {
        final count = records.length;
        final record = records[playback.currentIndex];
        return TrackLineCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Play journey',
                    onPressed: playback.isPlaying || count < 2
                        ? null
                        : playback.play,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      disabledBackgroundColor: AppColors.surfaceContainerHighest,
                      fixedSize: const Size(38, 38),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Pause journey',
                    onPressed: playback.isPlaying ? playback.pause : null,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      foregroundColor: AppColors.onSurface,
                      fixedSize: const Size(38, 38),
                    ),
                    icon: const Icon(Icons.pause_rounded, size: 20),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Reset journey',
                    onPressed: playback.reset,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      foregroundColor: AppColors.onSurface,
                      fixedSize: const Size(38, 38),
                    ),
                    icon: const Icon(Icons.replay_rounded, size: 20),
                  ),
                  const Spacer(),
                  const Text(
                    'Speed',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: playback.speed,
                        isDense: true,
                        style: AppTheme.telemetryStyle(fontSize: 13),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1×')),
                          DropdownMenuItem(value: 2, child: Text('2×')),
                          DropdownMenuItem(value: 4, child: Text('4×')),
                        ],
                        onChanged: (speed) {
                          if (speed != null) playback.setSpeed(speed);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Slider(
                value: count < 2 ? 0 : playback.currentIndex.toDouble(),
                min: 0,
                max: count < 2 ? 1 : (count - 1).toDouble(),
                divisions: count < 2 ? null : count - 1,
                label: '${playback.currentIndex + 1} / $count',
                onChanged: count < 2
                    ? null
                    : (value) => playback.seek(value.round()),
              ),
              Text(
                'Point ${playback.currentIndex + 1} of $count · '
                '${_formatTimestamp(context, record.timestamp)}',
                textAlign: TextAlign.center,
                style: AppTheme.telemetryStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              if (count == 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'One GPS record is available; playback needs at least two.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

String _formatTimestamp(BuildContext context, DateTime timestamp) {
  final localTime = timestamp.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatFullDate(localTime)} '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime))}';
}
