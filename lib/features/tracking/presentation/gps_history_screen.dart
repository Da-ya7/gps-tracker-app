import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../app/widgets/trackline_shell.dart';
import '../../../core/map/single_world_crs.dart';
import '../application/gps_history_map_data.dart';
import '../application/journey_playback_controller.dart';
import '../application/vehicle_history_provider.dart';
import '../data/gps_history_record.dart';
import '../data/history_time_range.dart';

enum _HistoryPreset { oneHour, today, twentyFourHours, custom }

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
  _HistoryPreset _preset = _HistoryPreset.oneHour;
  bool _showCustomRange = false;
  String? _rangeError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _from = _to.subtract(const Duration(hours: 1));
  }

  void _selectPreset(_HistoryPreset preset) {
    final now = DateTime.now();
    final roundedNow =
        DateTime(now.year, now.month, now.day, now.hour, now.minute);
    setState(() {
      _preset = preset;
      _rangeError = null;
      if (preset == _HistoryPreset.custom) {
        _showCustomRange = true;
        return;
      }
      _showCustomRange = false;
      _to = roundedNow;
      _from = switch (preset) {
        _HistoryPreset.oneHour =>
          roundedNow.subtract(const Duration(hours: 1)),
        _HistoryPreset.today =>
          DateTime(roundedNow.year, roundedNow.month, roundedNow.day),
        _HistoryPreset.twentyFourHours =>
          roundedNow.subtract(const Duration(hours: 24)),
        _HistoryPreset.custom => _from,
      };
    });
    if (preset != _HistoryPreset.custom) {
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final inShell = TrackLineShellScope.of(context);
    final history = ref.watch(vehicleHistoryProvider);
    final localizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final body = SafeArea(
      top: !inShell,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              _TopFilterBar(
                selectedPreset: _preset,
                isLoading: history.isLoading,
                canLoad: _rangeError == null,
                onSelectPreset: _selectPreset,
                onLoadHistory: _loadHistory,
              ),
              if (_showCustomRange || _rangeError != null) ...[
                const SizedBox(height: AppSpacing.md),
                SectionCard(
                  borderRadius: AppRadius.xl,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.date_range_rounded,
                            size: 18,
                            color: colors.primary,
                            semanticLabel: 'Choose a time range',
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Choose a time range',
                            style: textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final startSelector = _DateTimeSelector(
                            label: 'Start',
                            value: _from,
                            localizations: localizations,
                            onSelectDate: () => _selectDate(isStart: true),
                            onSelectTime: () => _selectTime(isStart: true),
                          );
                          final endSelector = _DateTimeSelector(
                            label: 'End',
                            value: _to,
                            localizations: localizations,
                            onSelectDate: () => _selectDate(isStart: false),
                            onSelectTime: () => _selectTime(isStart: false),
                          );
                          if (constraints.maxWidth >= 680) {
                            return Row(
                              children: [
                                Expanded(child: startSelector),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(child: endSelector),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              startSelector,
                              const SizedBox(height: AppSpacing.sm),
                              endSelector,
                            ],
                          );
                        },
                      ),
                      if (_rangeError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _rangeError!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // Keep semantics/title available for clarity without clutter.
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    'Choose a time range: '
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(_from.toLocal()))}'
                    ' – '
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(_to.toLocal()))}',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
              if (history.isLoading) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: const LinearProgressIndicator(minHeight: 4),
                ),
                if (history.records.isEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  const AppSkeleton(height: 280, borderRadius: AppRadius.xl),
                  const SizedBox(height: AppSpacing.md),
                  const AppSkeleton(height: 150, borderRadius: AppRadius.xl),
                ],
              ],
              if (history.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                ErrorState(
                  message: history.errorMessage!,
                  onRetry: history.from == null ? null : _retry,
                ),
              ],
              if (history.hasLoaded &&
                  history.records.isEmpty &&
                  history.errorMessage == null) ...[
                const SizedBox(height: AppSpacing.md),
                _EmptyHistory(
                  hasPreviousPage: history.hasPreviousPage,
                  pageNumber: history.pageNumber,
                  isLoading: history.isLoading,
                  onPreviousPage: _previousPage,
                ),
              ],
              if (history.records.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _HistoryJourney(
                  key: ObjectKey(history.records),
                  records: history.records,
                  pageNumber: history.pageNumber,
                  isLoading: history.isLoading,
                  hasPreviousPage: history.hasPreviousPage,
                  hasNextPage: history.hasNextPage,
                  onPreviousPage: _previousPage,
                  onNextPage: _nextPage,
                  tileProvider: widget.tileProvider,
                ),
              ] else if (!history.hasLoaded &&
                  !history.isLoading &&
                  history.errorMessage == null) ...[
                const SizedBox(height: AppSpacing.lg),
                const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Ready to replay telemetry',
                  message:
                      'Select a preset or custom range and load historical GPS fixes.',
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (inShell) return body;

    return Scaffold(
      backgroundColor: colors.surface,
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
        subtitle: 'Telemetry Replay',
      ),
      body: body,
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

class _TopFilterBar extends StatelessWidget {
  const _TopFilterBar({
    required this.selectedPreset,
    required this.isLoading,
    required this.canLoad,
    required this.onSelectPreset,
    required this.onLoadHistory,
  });

  final _HistoryPreset selectedPreset;
  final bool isLoading;
  final bool canLoad;
  final ValueChanged<_HistoryPreset> onSelectPreset;
  final VoidCallback onLoadHistory;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border),
          ),
          child: Wrap(
            spacing: 2,
            children: [
              _PresetPill(
                label: '1h',
                selected: selectedPreset == _HistoryPreset.oneHour,
                onTap: () => onSelectPreset(_HistoryPreset.oneHour),
              ),
              _PresetPill(
                label: 'Today',
                selected: selectedPreset == _HistoryPreset.today,
                onTap: () => onSelectPreset(_HistoryPreset.today),
              ),
              _PresetPill(
                label: '24h',
                selected: selectedPreset == _HistoryPreset.twentyFourHours,
                onTap: () => onSelectPreset(_HistoryPreset.twentyFourHours),
              ),
              _PresetPill(
                label: 'Custom Range',
                selected: selectedPreset == _HistoryPreset.custom,
                onTap: () => onSelectPreset(_HistoryPreset.custom),
              ),
            ],
          ),
        ),
        SizedBox(
          height: AppSpacing.minTouchTarget,
          child: FilledButton.icon(
            onPressed: isLoading || !canLoad ? null : onLoadHistory,
            icon: const Icon(
              Icons.sync_rounded,
              size: 18,
              semanticLabel: 'Load history',
            ),
            label: const Text('Load history'),
          ),
        ),
      ],
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.surfaceContainerLowest : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget - 8,
            minWidth: 44,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.labelCaps(
                  context,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
    final colors = AppColors.of(context);
    final localTime = value.toLocal();
    return TrackLineInsetPanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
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
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                textStyle: AppTypography.telemetry(fontSize: 12),
              ),
              icon: Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: colors.primary,
                semanticLabel: '$label date',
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
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                textStyle: AppTypography.telemetry(fontSize: 12),
              ),
              icon: Icon(
                Icons.schedule_rounded,
                size: 14,
                color: colors.secondary,
                semanticLabel: '$label time',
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
    return EmptyState(
      icon: Icons.route_outlined,
      message: hasPreviousPage
          ? 'No records on page $pageNumber.'
          : 'No GPS history was found for this time range.',
      actionLabel: hasPreviousPage ? 'Previous page' : null,
      actionIcon: Icons.chevron_left_rounded,
      onAction: hasPreviousPage && !isLoading ? onPreviousPage : null,
    );
  }
}

class _HistoryJourney extends StatefulWidget {
  const _HistoryJourney({
    required this.records,
    required this.pageNumber,
    required this.isLoading,
    required this.hasPreviousPage,
    required this.hasNextPage,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.tileProvider,
    super.key,
  });

  final List<GpsHistoryRecord> records;
  final int pageNumber;
  final bool isLoading;
  final bool hasPreviousPage;
  final bool hasNextPage;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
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
  late final _locations =
      _mapData.points.map((point) => point.location).toList(growable: false);
  late final bool _hasDistinctLocations =
      _locations.length > 1 && _locations.any((point) => point != _locations[0]);
  late final List<Polyline> _polylines = _mapData.polylinePoints.length > 1
      ? [
          Polyline(
            points: _mapData.polylinePoints,
            color: AppColors.light.primaryContainer,
            strokeWidth: 4,
          ),
        ]
      : const [];
  late final List<Marker> _historyMarkers = _mapData.points
      .map((point) => _buildHistoryMarker(point, _mapData.points.length))
      .toList(growable: false);

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (_mapData.points.isEmpty) {
      return const EmptyState(
        icon: Icons.location_off_outlined,
        message: 'This history page has no valid coordinates to map.',
      );
    }

    final heroMapAndPlayback = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          borderRadius: AppRadius.xl,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl - 1),
            child: SizedBox(
              height: 310,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      crs: const SingleWorldEpsg3857(),
                      initialCenter: _mapData.points.first.location,
                      initialZoom: 14,
                      initialCameraFit: _hasDistinctLocations
                          ? CameraFit.coordinates(
                              coordinates: _locations,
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
                      if (_polylines.isNotEmpty)
                        PolylineLayer(
                          drawInSingleWorld: true,
                          polylines: _polylines,
                        ),
                      MarkerLayer(markers: _historyMarkers),
                      AnimatedBuilder(
                        animation: _playback,
                        builder: (context, _) {
                          final point = _mapData.points[_playback.currentIndex];
                          return MarkerLayer(
                            markers: [
                              Marker(
                                key: const ValueKey('history-playback-marker'),
                                point: point.location,
                                width: 52,
                                height: 52,
                                child: Semantics(
                                  label: 'Journey playback position',
                                  child: Tooltip(
                                    message: 'Journey playback position',
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: colors.primaryContainer
                                                .withValues(alpha: 0.24),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: colors.primary,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: colors.primary
                                                    .withValues(alpha: 0.28),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.play_arrow_rounded,
                                              color: Colors.white,
                                              size: 18,
                                              semanticLabel:
                                                  'Playback position',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      DefaultTextStyle.merge(
                        style: const TextStyle(fontSize: 7.5),
                        child: const SimpleAttributionWidget(
                          source: Text('OpenStreetMap contributors'),
                          alignment: Alignment.bottomRight,
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: AppSpacing.md,
                    left: AppSpacing.md,
                    child: AnimatedBuilder(
                      animation: _playback,
                      builder: (context, _) => StatusBadge(
                        label: _playback.isPlaying
                            ? 'Replay active'
                            : 'Replay ready',
                        tone: _playback.isPlaying
                            ? StatusBadgeTone.live
                            : StatusBadgeTone.neutral,
                        animateDot: _playback.isPlaying,
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppSpacing.md,
                    right: AppSpacing.md,
                    child: StatusBadge(
                      label: '${_mapData.points.length} fixes',
                      tone: StatusBadgeTone.active,
                      showDot: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _PlaybackControls(
          records: _mapData.points.map((point) => point.record).toList(
                growable: false,
              ),
          playback: _playback,
        ),
      ],
    );

    final telemetryTable = SectionCard(
      borderRadius: AppRadius.xl,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recorded GPS points (${widget.records.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.records.length} GPS '
                        '${widget.records.length == 1 ? 'record' : 'records'} · '
                        'Page ${widget.pageNumber}',
                        style: AppTypography.telemetry(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Previous history page',
                  onPressed: widget.isLoading || !widget.hasPreviousPage
                      ? null
                      : widget.onPreviousPage,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceContainerLow,
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                  ),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    semanticLabel: 'Previous history page',
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Next history page',
                  onPressed: widget.isLoading || !widget.hasNextPage
                      ? null
                      : widget.onNextPage,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceContainerLow,
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                  ),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    semanticLabel: 'Next history page',
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            color: colors.surfaceContainerLow,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text('TIME', style: AppTypography.labelCaps(context)),
                ),
                Expanded(
                  flex: 4,
                  child:
                      Text('LAT / LNG', style: AppTypography.labelCaps(context)),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'SPEED',
                    textAlign: TextAlign.right,
                    style: AppTypography.labelCaps(context),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 280,
            child: AnimatedBuilder(
              animation: _playback,
              builder: (context, _) {
                return ListView.separated(
                  itemCount: _mapData.points.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: colors.divider),
                  itemBuilder: (context, index) {
                    final point = _mapData.points[index];
                    final record = point.record;
                    final isCurrent = index == _playback.currentIndex;

                    return InkWell(
                      onTap: () => _playback.seek(index),
                      child: Container(
                        color: isCurrent
                            ? colors.surfaceContainer.withValues(alpha: 0.7)
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md - 1,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? colors.primary
                                          : colors.outlineVariant,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _formatShortTime(
                                          context, record.timestamp),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.telemetry(
                                        fontSize: 11.5,
                                        fontWeight: isCurrent
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isCurrent
                                            ? colors.primary
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                '${record.latitude.toStringAsFixed(5)}, '
                                '${record.longitude.toStringAsFixed(5)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.telemetry(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${record.speed.toStringAsFixed(1)} km/h',
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.telemetry(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppSpacing.desktopBreakpoint;
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: heroMapAndPlayback),
              const SizedBox(width: AppSpacing.lg),
              Expanded(flex: 5, child: telemetryTable),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heroMapAndPlayback,
            const SizedBox(height: AppSpacing.md),
            telemetryTable,
          ],
        );
      },
    );
  }

  Marker _buildHistoryMarker(GpsHistoryMapPoint point, int count) {
    final colors = AppColors.light;
    final isStart = point.sequence == 1;
    final isEnd = point.sequence == count && count > 1;
    final color = isStart
        ? colors.primary
        : isEnd
            ? colors.inverseSurface
            : colors.secondary;
    final label = isStart
        ? 'First historical point'
        : isEnd
            ? 'Last historical point'
            : 'GPS point ${point.sequence}';
    return Marker(
      point: point.location,
      width: isStart || isEnd ? 30 : 18,
      height: isStart || isEnd ? 30 : 18,
      child: Semantics(
        label: label,
        child: Tooltip(
          message: label,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: colors.shadowColor,
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: isStart || isEnd
                ? Center(
                    child: Icon(
                      isStart ? Icons.trip_origin_rounded : Icons.flag_rounded,
                      color: Colors.white,
                      size: 14,
                      semanticLabel: label,
                    ),
                  )
                : null,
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
    final colors = AppColors.of(context);
    return AnimatedBuilder(
      animation: playback,
      builder: (context, _) {
        final record = records[playback.currentIndex];
        final canPlay = records.length > 1;
        final canStepBack = playback.currentIndex > 0;
        final canStepForward = playback.currentIndex < records.length - 1;
        final firstTime = records.first.timestamp;
        final lastTime = records.last.timestamp;
        final elapsed = record.timestamp.difference(firstTime);

        return SectionCard(
          borderRadius: AppRadius.xl,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      'FIX ${playback.currentIndex + 1}/${records.length}',
                      style: AppTypography.telemetry(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _formatTimestamp(context, record.timestamp),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.telemetry(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      '${record.speed.toStringAsFixed(1)} km/h',
                      style: AppTypography.telemetry(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (records.length > 1) ...[
                Slider(
                  value: playback.currentIndex.toDouble(),
                  min: 0,
                  max: (records.length - 1).toDouble(),
                  divisions: records.length - 1,
                  label: 'Fix ${playback.currentIndex + 1}',
                  onChanged: (value) => playback.seek(value.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatShortTime(context, firstTime),
                      style: AppTypography.telemetry(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                        color: colors.mutedText,
                      ),
                    ),
                    Text(
                      'Elapsed ${_formatDuration(elapsed)}',
                      style: AppTypography.telemetry(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _formatShortTime(context, lastTime),
                      style: AppTypography.telemetry(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                        color: colors.mutedText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  IconButton(
                    tooltip: 'Rewind 5 points',
                    onPressed: canStepBack
                        ? () => playback.seek(playback.currentIndex - 5)
                        : null,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    icon: const Icon(
                      Icons.replay_5_rounded,
                      semanticLabel: 'Rewind 5 points',
                    ),
                  ),
                  IconButton.filled(
                    tooltip:
                        playback.isPlaying ? 'Pause journey' : 'Play journey',
                    onPressed: canPlay
                        ? (playback.isPlaying ? playback.pause : playback.play)
                        : null,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      disabledBackgroundColor: colors.surfaceContainerHighest,
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    icon: Icon(
                      playback.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      semanticLabel:
                          playback.isPlaying ? 'Pause journey' : 'Play journey',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Forward 5 points',
                    onPressed: canStepForward
                        ? () => playback.seek(playback.currentIndex + 5)
                        : null,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    icon: const Icon(
                      Icons.forward_5_rounded,
                      semanticLabel: 'Forward 5 points',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reset journey',
                    onPressed: canPlay ? playback.reset : null,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceContainerLow,
                      foregroundColor: colors.onSurface,
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    icon: const Icon(
                      Icons.restart_alt_rounded,
                      semanticLabel: 'Reset journey',
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final speed in const [1, 2, 4])
                          _SpeedChip(
                            label: '$speed×',
                            selected: playback.speed == speed,
                            onTap: () => playback.setSpeed(speed),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.surfaceContainerLowest : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget - 6,
            minWidth: 36,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.telemetry(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _formatTimestamp(BuildContext context, DateTime timestamp) {
  final localTime = timestamp.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatMediumDate(localTime)} '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime))}';
}

String _formatShortTime(BuildContext context, DateTime timestamp) {
  final localTime = timestamp.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime));
}

String _formatDuration(Duration duration) {
  final abs = duration.isNegative ? Duration.zero : duration;
  final hours = abs.inHours.toString().padLeft(2, '0');
  final minutes = (abs.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (abs.inSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}
