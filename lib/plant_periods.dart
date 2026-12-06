const plantMonthShortNames = [
  'Jan',
  'Fév',
  'Mar',
  'Avr',
  'Mai',
  'Juin',
  'Juil',
  'Août',
  'Sep',
  'Oct',
  'Nov',
  'Déc',
];

const _monthsBySeason = {
  'hiver': {12, 1, 2},
  'printemps': {3, 4, 5},
  'ete': {6, 7, 8},
  'automne': {9, 10, 11},
};

const _monthNumbers = {
  'janvier': 1,
  'janv': 1,
  'jan': 1,
  'fevrier': 2,
  'fevr': 2,
  'fev': 2,
  'mars': 3,
  'mar': 3,
  'avril': 4,
  'avr': 4,
  'mai': 5,
  'juin': 6,
  'jun': 6,
  'juillet': 7,
  'juil': 7,
  'jul': 7,
  'aout': 8,
  'aou': 8,
  'septembre': 9,
  'sept': 9,
  'sep': 9,
  'octobre': 10,
  'oct': 10,
  'novembre': 11,
  'nov': 11,
  'decembre': 12,
  'dec': 12,
};

final _monthPattern = RegExp(
  r'\b(janvier|janv|jan|fevrier|fevr|fev|mars|mar|avril|avr|mai|juin|jun|juillet|juil|jul|aout|aou|septembre|sept|sep|octobre|oct|novembre|nov|decembre|dec)\b',
);

Set<int> floweringMonthsForPeriod(String? floweringPeriod) {
  if (floweringPeriod == null || floweringPeriod.trim().isEmpty) return {};

  final normalized = _normalizeFrenchText(floweringPeriod);
  final months = <int>{};
  if (RegExp(
    r"\btous\b|\btoutes\b|\btoute\s+l['’]?\s*annee\b|\btoute\s+annee\b|\bannee\s+entiere\b",
  ).hasMatch(normalized)) {
    months.addAll(List<int>.generate(12, (index) => index + 1));
  }

  final matches = _monthPattern.allMatches(normalized).toList();
  for (var index = 0; index < matches.length; index++) {
    final startMatch = matches[index];
    final startMonth = _monthNumbers[startMatch.group(1)!]!;
    months.add(startMonth);

    if (index + 1 >= matches.length) continue;
    final endMatch = matches[index + 1];
    final separator = normalized.substring(startMatch.end, endMatch.start);
    if (!RegExp(
      r"\b(?:a|au|jusque|jusqu['’]?a|jusqu['’]?au)\b|[-–—]",
    ).hasMatch(separator)) {
      continue;
    }

    final endMonth = _monthNumbers[endMatch.group(1)!]!;
    var month = startMonth;
    for (var step = 0; step < 12 && month != endMonth; step++) {
      month = month % 12 + 1;
      months.add(month);
    }
  }

  for (final entry in _monthsBySeason.entries) {
    if (RegExp('\\b${entry.key}\\b').hasMatch(normalized)) {
      months.addAll(entry.value);
    }
  }
  return months;
}

Set<int> floweringMonthsForSeason(String season) {
  final normalized = _normalizeFrenchText(season);
  return Set<int>.of(_monthsBySeason[normalized] ?? const {});
}

String _normalizeFrenchText(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp('[àáâä]'), 'a')
      .replaceAll(RegExp('[èéêë]'), 'e')
      .replaceAll(RegExp('[ìíîï]'), 'i')
      .replaceAll(RegExp('[òóôö]'), 'o')
      .replaceAll(RegExp('[ùúûü]'), 'u')
      .replaceAll('ç', 'c');
}
