// 정지의 배선 — 이슈 #831. 명세: docs/specs/account-suspension.md (AC-18)
//
// 부품마다 테스트가 있어도, 앱이 그 부품을 잇지 않으면 정지된 사람에게 홈이 뜬다. 여기서는 잇는 자리
// 둘만 잰다.
//
// 1. `main.dart` 가 `AuthedClient.instance` 의 정지 훅을 `AuthState.markSuspended` 에 잇는다. 그것도
//    `AuthState.init()` 보다 **먼저** — 앱을 켤 때의 `GET /auth/me` 가 정지를 처음 알리는 요청이다.
//    `main()` 은 플러그인을 띄워서 테스트에서 돌릴 수 없으므로, `boot_zone_test` 처럼 소스를 읽는다.
// 2. 앱의 진짜 라우터(`appRouter`)가 정지면 정지 안내를 띄운다 — 경로가 등록돼 있고 규칙이 이어져 있다.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heat_trip_flutter/app/app_router.dart';
import 'package:heat_trip_flutter/v2/data/auth_state.dart';
import 'package:heat_trip_flutter/v2/screens/suspended_screen.dart';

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
  tearDown(AuthState.resetForTest);

  test('앱이 뜰 때 정지 훅을 정지 상태에 잇는다', () {
    final source = _code(File('lib/main.dart'));

    final hookAt = source.indexOf('AuthedClient.instance.onAccountSuspended =');
    expect(hookAt, greaterThanOrEqualTo(0),
        reason: '훅이 없으면 AuthedClient 는 정지를 알아도 아무에게도 말하지 않는다');
    final hookBody = source.substring(hookAt, source.indexOf('};', hookAt));
    expect(hookBody, contains('AuthState.markSuspended('));

    final initAt = source.indexOf('AuthState.init()');
    expect(initAt, greaterThan(hookAt),
        reason: '앱을 켤 때의 GET /auth/me 가 정지를 처음 알리는 요청이다 — 훅이 그 뒤에 이어지면 그 403 을 놓친다');
  });

  testWidgets('앱의 라우터에 정지 안내 경로가 있다', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'intro_seen_v1': true});
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    AuthState.markSuspended('정지 문구');

    await tester.pumpWidget(MaterialApp.router(routerConfig: appRouter));
    await tester.pumpAndSettle();

    expect(find.byType(SuspendedScreen), findsOneWidget,
        reason: '앱은 /home 에서 시작한다 — 정지면 홈이 아니라 정지 안내가 떠야 한다');
    expect(find.text('정지 문구'), findsOneWidget, reason: '라우트가 상태의 문구를 화면에 넘긴다');
  });
}
