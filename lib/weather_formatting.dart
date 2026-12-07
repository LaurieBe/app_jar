String formatWeatherTemperature(double temperature) {
  final formatted = temperature
      .toStringAsFixed(1)
      .replaceFirst(RegExp(r'\.0$'), '')
      .replaceAll('.', ',');
  return '$formatted °C';
}

String formatWeatherDay(DateTime date, {bool abbreviated = false}) {
  final today = DateTime.now();
  final calendarDay = DateTime(date.year, date.month, date.day);
  final todayCalendarDay = DateTime(today.year, today.month, today.day);
  if (calendarDay == todayCalendarDay) {
    return abbreviated ? 'Auj.' : 'Aujourd’hui';
  }
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  if (calendarDay == tomorrow) return abbreviated ? 'Dem.' : 'Demain';

  const fullWeekdays = [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];
  const shortWeekdays = [
    'lun.',
    'mar.',
    'mer.',
    'jeu.',
    'ven.',
    'sam.',
    'dim.',
  ];
  final weekday = abbreviated
      ? shortWeekdays[date.weekday - 1]
      : fullWeekdays[date.weekday - 1];
  return '$weekday ${date.day}/${date.month}';
}
