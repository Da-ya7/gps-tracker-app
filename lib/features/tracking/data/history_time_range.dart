String? validateHistoryTimeRange(DateTime from, DateTime to) {
  if (from.isAfter(to)) {
    return 'Start time must be earlier than or equal to end time.';
  }

  return null;
}
