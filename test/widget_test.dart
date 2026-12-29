import 'package:flutter_test/flutter_test.dart';
import 'package:social_engage_ai/config/app_config.dart';

void main() {
  test('AppConfig includes all 4 social platforms and 6 comment tones', () {
    expect(AppConfig.platforms.length, 4);
    expect(AppConfig.commentTones.length, 6);
    expect(AppConfig.inboxTones.length, 6);
    expect(AppConfig.defaultBaseUrl, 'https://engage.smartsolx.com');
  });
}
