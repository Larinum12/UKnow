import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prod/features/product/product_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ru'));
  test('agent summaries show human dates', () {
    final y = DateTime.now().year;
    expect(humanDates('Создать задачу на $y-12-16'), 'Создать задачу на 16 декабря');
    expect(humanDates('Срок 2030-01-05'), 'Срок 5 января 2030');
    expect(humanDates('без дат 12-16'), 'без дат 12-16');
  });
}
