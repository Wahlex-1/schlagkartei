/// The farm year everywhere in the app: November to October, named after the
/// year of its October, i.e. of its harvest (docs/SPEC.md §9, ADR-034, ADR-105).
int seasonOf(DateTime day) => day.month >= 11 ? day.year + 1 : day.year;

/// The yearly questions (plot description) are asked from March, when the year's
/// training and soil care are known, until the season ends in October.
bool seasonSurveyOpen(DateTime day) => day.month >= 3 && day.month <= 10;
