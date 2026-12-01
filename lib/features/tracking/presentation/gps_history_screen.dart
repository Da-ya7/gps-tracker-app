import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to dashboard',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/session');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('GPS history'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Choose a time range',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        _DateTimeSelector(
                          label: 'Start',
                          value: _from,
                          localizations: localizations,
                          onSelectDate: () => _selectDate(isStart: true),
                          onSelectTime: () => _selectTime(isStart: true),
                        ),
                        _DateTimeSelector(
                          label: 'End',
                          value: _to,
                          localizations: localizations,
                          onSelectDate: () => _selectDate(isStart: false),
                          onSelectTime: () => _selectTime(isStart: false),
                        ),
                        if (_rangeError != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _rangeError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: history.isLoading || _rangeError != null
                              ? null
                              : _loadHistory,
                          icon: const Icon(Icons.search),
                          label: const Text('Load history'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (history.isLoading) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
                if (history.errorMessage != null)
                  _HistoryError(
                    message: history.errorMessage!,
                    onRetry: history.from == null ? null : _retry,
                  ),
                if (history.hasLoaded &&
                    history.records.isEmpty &&
                    history.errorMessage == null)
                  _EmptyHistory(
                    hasPreviousPage: history.hasPreviousPage,
                    pageNumber: history.pageNumber,
                    isLoading: history.isLoading,
                    onPreviousPage: _previousPage,
                  ),
                if (history.records.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${history.records.length} GPS '
                              '${history.records.length == 1 ? 'record' : 'records'} · '
                              'Page ${history.pageNumber}',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Previous history page',
                            onPressed:
                                history.isLoading || !history.hasPreviousPage
                                    ? null
                                    : _previousPage,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            tooltip: 'Next history page',
                            onPressed: history.isLoading || !history.hasNextPage
                                ? null
                                : _nextPage,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                  ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          OutlinedButton.icon(
            onPressed: onSelectDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(localizations.formatMediumDate(localTime)),
          ),
          OutlinedButton.icon(
            onPressed: onSelectTime,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(
              localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime)),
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
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              hasPreviousPage
                  ? 'No records on page $pageNumber.'
                  : 'No GPS history was found for this time range.',
              textAlign: TextAlign.center,
            ),
            if (hasPreviousPage) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: isLoading ? null : onPreviousPage,
                icon: const Icon(Icons.chevron_left),
                label: const Text('Previous page'),
              ),
            ],
          ],
        ),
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
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('This history page has no valid coordinates to map.'),
        ),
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
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 420,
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
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.gps_tracker_app',
                  maxZoom: 19,
                  tileProvider: _tileProvider,
                ),
                if (_mapData.polylinePoints.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _mapData.polylinePoints,
                        color: Theme.of(context).colorScheme.primary,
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
                          child: const Tooltip(
                            message: 'Journey playback position',
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.deepPurple,
                                shape: BoxShape.circle,
                                border: Border.fromBorderSide(
                                  BorderSide(color: Colors.white, width: 3),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 5,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.play_arrow,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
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
        const SizedBox(height: 12),
        ExpansionTile(
          title: Text('Recorded GPS points (${widget.records.length})'),
          children: [
            SizedBox(
              height: 240,
              child: ListView.builder(
                itemCount: widget.records.length,
                itemBuilder: (context, index) {
                  final record = widget.records[index];
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      child: Text('${index + 1}'),
                    ),
                    title: Text(_formatTimestamp(context, record.timestamp)),
                    subtitle: Text(
                      '${record.latitude.toStringAsFixed(6)}, '
                      '${record.longitude.toStringAsFixed(6)}'
                      ' · ${record.speed.toStringAsFixed(1)} km/h',
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Marker _buildHistoryMarker(GpsHistoryMapPoint point, int count) {
    final isStart = point.sequence == 1;
    final isEnd = point.sequence == count && count > 1;
    final color = isStart
        ? Colors.green.shade700
        : isEnd
            ? Colors.red.shade700
            : Colors.blueGrey.shade700;
    return Marker(
      point: point.location,
      width: 38,
      height: 38,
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
          ),
          child: Center(
            child: isStart || isEnd
                ? const Icon(Icons.location_on, color: Colors.white, size: 20)
                : Text(
                    '${point.sequence}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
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
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
                      icon: const Icon(Icons.play_arrow),
                    ),
                    IconButton(
                      tooltip: 'Pause journey',
                      onPressed: playback.isPlaying ? playback.pause : null,
                      icon: const Icon(Icons.pause),
                    ),
                    IconButton(
                      tooltip: 'Reset journey',
                      onPressed: playback.reset,
                      icon: const Icon(Icons.replay),
                    ),
                    const Spacer(),
                    const Text('Speed'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: playback.speed,
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1×')),
                        DropdownMenuItem(value: 2, child: Text('2×')),
                        DropdownMenuItem(value: 4, child: Text('4×')),
                      ],
                      onChanged: (speed) {
                        if (speed != null) playback.setSpeed(speed);
                      },
                    ),
                  ],
                ),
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
                ),
                if (count == 1)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'One GPS record is available; playback needs at least two.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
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
