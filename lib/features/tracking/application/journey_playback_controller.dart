import 'dart:async';

import 'package:flutter/foundation.dart';

class JourneyPlaybackController extends ChangeNotifier {
  JourneyPlaybackController({
    required this.pointCount,
    this.baseInterval = const Duration(seconds: 1),
  }) {
    if (pointCount < 0) {
      throw ArgumentError.value(
          pointCount, 'pointCount', 'Must not be negative');
    }
    if (baseInterval.inMilliseconds < 1) {
      throw ArgumentError.value(
        baseInterval,
        'baseInterval',
        'Must be at least one millisecond',
      );
    }
  }

  final int pointCount;
  final Duration baseInterval;
  Timer? _timer;
  int _currentIndex = 0;
  int _speed = 1;
  bool _isPlaying = false;
  bool _disposed = false;

  int get currentIndex => _currentIndex;
  int get speed => _speed;
  bool get isPlaying => _isPlaying;

  void play() {
    if (_disposed || pointCount < 2 || _isPlaying) return;
    if (_currentIndex >= pointCount - 1) _currentIndex = 0;
    _isPlaying = true;
    _startTimer();
    notifyListeners();
  }

  void pause() {
    if (_disposed || !_isPlaying) return;
    _isPlaying = false;
    _cancelTimer();
    notifyListeners();
  }

  void reset() {
    if (_disposed) return;
    _isPlaying = false;
    _cancelTimer();
    _currentIndex = 0;
    notifyListeners();
  }

  void seek(int index) {
    if (_disposed || pointCount == 0) return;
    _currentIndex = index < 0
        ? 0
        : index >= pointCount
            ? pointCount - 1
            : index;
    if (_currentIndex == pointCount - 1 && _isPlaying) {
      _isPlaying = false;
      _cancelTimer();
    }
    notifyListeners();
  }

  void setSpeed(int speed) {
    if (_disposed) return;
    if (speed != 1 && speed != 2 && speed != 4) {
      throw ArgumentError.value(speed, 'speed', 'Use 1×, 2×, or 4×');
    }
    if (_speed == speed) return;
    _speed = speed;
    if (_isPlaying) _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _cancelTimer();
    final milliseconds = baseInterval.inMilliseconds ~/ _speed;
    _timer = Timer.periodic(
      Duration(milliseconds: milliseconds < 1 ? 1 : milliseconds),
      (_) => _advance(),
    );
  }

  void _advance() {
    if (_disposed || !_isPlaying) return;
    if (_currentIndex < pointCount - 1) _currentIndex++;
    if (_currentIndex >= pointCount - 1) {
      _isPlaying = false;
      _cancelTimer();
    }
    notifyListeners();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _isPlaying = false;
    _cancelTimer();
    super.dispose();
  }
}
