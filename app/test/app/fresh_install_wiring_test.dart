// 새로 깐 앱의 배선 — 이슈 #703.
//
// `AuthState.forgetLoginIfFreshInstall()` 은 SharedPreferences 가 비었는가로 "새로 깔렸다" 를
// 가른다. 그래서 **무엇보다 먼저** 돌아야 한다. 다른 코드가 먼저 값을 쓰면 새로 깐 앱도 옛 버전에서
// 올라온 것처럼 보이고, 키체인에 남은 옛 로그인이 그대로 살아난다. `main()` 은 플러그인을 띄워서
// 테스트에서 돌릴 수 없으므로, `boot_zone_test` 처럼 소스를 읽는다.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 주석은 뺀다 — 이 배선을 설명하는 주석이 자기 검사를 통과시키면 안 된다.
String _code(File f) => f
    .readAsStringSync()
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
    .split('\n')
    .map((l) {
      final i = l.indexOf('//');
      return i < 0 ? l : l.substring(0, i);
    })
    .join('\n');

void main() {
  final source = _code(File('lib/main.dart'));

  test('앱이 뜰 때 기다려서 새로 깔렸는지 본다', () {
    expect(source, contains('await AuthState.forgetLoginIfFreshInstall()'),
        reason: '기다리지 않으면 아래의 토큰 읽기와 경주한다');
  });

  test('바인딩을 잇자마자, 첫 번째로 기다리는 단계다 — 그 사이에 아무것도 끼지 않는다', () {
    final bindingAt = source.indexOf('WidgetsFlutterBinding.ensureInitialized()');
    final forgetAt = source.indexOf('await AuthState.forgetLoginIfFreshInstall()');
    expect(bindingAt, greaterThanOrEqualTo(0));
    expect(forgetAt, greaterThan(bindingAt),
        reason: '바인딩 전에 부르면 SharedPreferences 가 안 열려, 아무것도 안 지우고 조용히 지나간다');
    expect(source.indexOf('await ', bindingAt), forgetAt,
        reason: '그 사이의 시작 단계가 SharedPreferences 에 먼저 쓰면 새로 깐 앱을 못 가른다');
  });

  test('그것이 저장소를 만지는 다른 어떤 시작 단계보다 앞이다', () {
    final forgetAt = source.indexOf('AuthState.forgetLoginIfFreshInstall()');
    for (final later in [
      'FlutterNaverMap()',
      'LocationService.restorePaused()',
      'AvatarBorderStore()',
      'migrateLegacyToken()',
      'AuthState.init()',
    ]) {
      final at = source.indexOf(later);
      expect(at, greaterThan(forgetAt),
          reason: '$later 가 먼저 돌면 새로 깐 앱의 SharedPreferences 가 비어 있지 않을 수 있다');
    }
  });
}
