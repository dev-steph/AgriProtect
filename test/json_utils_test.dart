import 'package:agriprotect_app/utils/json_utils.dart';
import 'package:agriprotect_app/widgets/ui_bits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseNum accepts Prisma decimal strings and numbers', () {
    expect(parseNum('500'), 500);
    expect(parseNum('50.25'), 50.25);
    expect(parseNum(100), 100);
    expect(parseNum(null), isNull);
    expect(parseNumOr('not-a-number'), 0);
  });

  test('money formats string decimals without throwing', () {
    expect(money('500'), 'K 500');
    expect(money('1000.5'), contains('1,000'));
    expect(money(null), 'K 0');
  });
}
