const profileWorkFormats = ['Удалённо', 'Гибрид', 'В офисе'];

enum WorkSchedule {
  fullTime('Полный день'),
  flexible('Гибкий'),
  partTime('Частичная занятость');

  const WorkSchedule(this.label);

  final String label;
}
