import 'package:flutter_test/flutter_test.dart';
import 'package:power_alert/services/auth_service.dart';

void main() {
  test('normalizePhone strips formatting and the local leading zero', () {
    expect(AuthService.normalizePhone('+94', '077 123 4567'), '+94771234567');
    expect(AuthService.normalizePhone('94', '(77) 123-4567'), '+94771234567');
  });

  test('isValidE164', () {
    expect(AuthService.isValidE164('+94771234567'), isTrue);
    expect(AuthService.isValidE164('0771234567'), isFalse);
    expect(AuthService.isValidE164('+9412'), isFalse);
  });

  test('phoneToEmail is stable and hidden from the user', () {
    expect(AuthService.phoneToEmail('+94771234567'), 'p94771234567@phone.batterylab.app');
  });
}
