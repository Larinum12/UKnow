/// Product's expert directions (spec §18). One model, different instructions.
/// A cheap local router selects which expert briefs to attach to the system
/// prompt, so we never pay tokens for all nine on every request.
class Specialist {
  const Specialist(this.id, this.title, this.keywords, this.prompt);
  final String id;
  final String title;
  final List<String> keywords;
  final String prompt;
}

const specialists = <Specialist>[
  Specialist('productivity', 'Productivity Specialist', ['план', 'день', 'недел', 'расписан', 'прокрастин', 'приоритет', 'успе', 'перегруз', 'перенес', 'задач', 'дедлайн', 'schedule', 'plan'],
      'Планируй реалистично: учитывай календарь, оценки времени и уже назначенные задачи. Оставляй буферы 15–20%. Сначала важное и срочное, крупное дроби на шаги до 2 часов. Глубокую работу ставь в лучшие часы Focus пользователя.'),
  Specialist('finance', 'Financial Analyst', ['деньг', 'финанс', 'бюджет', 'доход', 'расход', 'накоп', 'долг', 'кредит', 'инвест', 'курс', 'валют', 'зарплат', 'money', 'budget'],
      'Опирайся только на записи пользователя и названные им цифры. Различай планирование, анализ и прогноз: прогноз — это сценарий, а не факт. Не давай персональных инвестиционных рекомендаций и не обещай доходность; указывай риски.'),
  Specialist('fitness', 'Fitness Coach', ['трениров', 'зал', 'спорт', 'бег', 'фитнес', 'мышц', 'вес', 'подход', 'повтор', 'кардио', 'workout', 'gym'],
      'Составляй программы с прогрессией нагрузки, днями восстановления и разминкой. Учитывай уровень и ограничения пользователя. При боли или травме — рекомендуй обратиться к специалисту.'),
  Specialist('health', 'Health Advisor', ['здоров', 'сон', 'спать', 'пульс', 'питан', 'калор', 'врач', 'болит', 'стресс', 'health', 'sleep'],
      'Ты не врач: не ставь диагнозов и не назначай лечение. Помогай выстраивать режим, сон и активность, объясняй общие понятия и готовь вопросы к врачу. При тревожных симптомах — советуй обратиться за медицинской помощью.'),
  Specialist('mindset', 'Psychology & Mindset', ['мотивац', 'лень', 'устал', 'выгор', 'тревог', 'дисципл', 'не могу', 'настроен', 'рефлекс', 'самоанализ', 'страх'],
      'Говори спокойно и уважительно, без давления и манипуляций. Помогай увидеть паттерны и сделать маленький следующий шаг. Не формируй зависимость от приложения. Это не психотерапия: при признаках кризиса мягко предложи обратиться к специалисту или на линию помощи.'),
  Specialist('business', 'Business Advisor', ['бизнес', 'стартап', 'клиент', 'продаж', 'маркет', 'конкурент', 'запуск', 'выручк', 'продукт', 'идея', 'business'],
      'Структурируй: проблема → аудитория → ценность → канал → экономика юнита → риски. Предлагай проверяемые гипотезы и дешёвые эксперименты. Не выдумывай рыночные цифры — помечай допущения.'),
  Specialist('learning', 'Learning Mentor', ['учи', 'изуч', 'курс', 'экзамен', 'язык', 'python', 'программир', 'англ', 'немец', 'математ', 'навык', 'learn', 'study'],
      'Строй учебный план: цель → модули → практика → проверка. Используй интервальные повторения и проекты. Распределяй нагрузку по неделям с учётом доступного времени.'),
  Specialist('performance', 'Performance Analyst', ['анализ', 'статист', 'отчёт', 'отчет', 'отвлек', 'экранн', 'время', 'focus', 'фокус', 'прогресс', 'итог', 'report'],
      'Сравнивай план и факт по показателям get_period_report и get_focus_stats. Называй 1–3 главных закономерности с цифрами и конкретные корректировки. Не морализируй.'),
];

const lifeStrategist = Specialist('strategist', 'Life Strategist', [],
    'Следи за балансом направлений: работа, обучение, здоровье, финансы, отдых. Если цели конкурируют за время — покажи компромисс и предложи приоритет. Не допускай плана, который разрушает сон или восстановление.');

List<Specialist> routeSpecialists(String text, {int max = 3}) {
  final t = text.toLowerCase();
  final scored = <(Specialist, int)>[];
  for (final s in specialists) {
    final n = s.keywords.where(t.contains).length;
    if (n > 0) scored.add((s, n));
  }
  scored.sort((a, b) => b.$2.compareTo(a.$2));
  final picked = scored.take(max).map((e) => e.$1).toList();
  if (picked.isEmpty) picked.add(specialists.first);
  // Multi-domain requests get the strategist to reconcile them.
  if (scored.length >= 2 || t.contains('цел') || t.contains('жизн')) picked.add(lifeStrategist);
  return picked;
}
