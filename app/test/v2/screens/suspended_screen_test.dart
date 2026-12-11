// 정지 안내 — 이슈 #831. 명세: docs/specs/account-suspension.md (AC-7 · AC-11 · AC-12 · AC-13)
//
// 두 가지를 잰다.
//
// 1. 화면 — 서버 문구를 글자 그대로 보이고, 두 버튼이 제 일을 하는가.
// 2. 쓰는 도중에 정지되면 — 홈 위에 `Navigator.push` 로 얹힌 화면(채팅 같은)이 있을 때, 그 화면의
//    요청이 정지 응답을 받으면 **얹힌 화면까지 걷히고** 정지 안내만 남는가. 라우터가 `/home` 페이지를
//    `/suspended` 로 갈아 끼우면 그 위에 얹힌 화면도 함께 제거된다(Flutter `Navigator.pages` 의 규칙).
//    그 규칙에 기대므로, 순수 함수 표가 아니라 진짜 `GoRouter` 와 진짜 `AuthedClient` 로 잰다.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heat_trip_flutter/app/auth_redirect.dart';
import 'package:heat_trip_flutter/core/net/auth_token_store.dart';
import 'package:heat_trip_flutter/core/net/authed_client.dart';
import 'package:heat_trip_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:heat_trip_flutter/v2/data/auth_state.dart';
import 'package:heat_trip_flutter/v2/screens/settings_screen.dart' show OperatorContact;
import 'package:heat_trip_flutter/v2/screens/suspended_screen.dart';

const _base = 'https://api.example.test';

const _message = '운영 정책 위반으로 이용이 정지된 계정입니다. 계정 삭제와 로그아웃만 할 수 있습니다. '
    '정지는 2026년 12월 18일 09:00(한국 시각)에 풀립니다.';

class _Tokens implements AuthTokenStore {
  String? access = 'stored-access-token';

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<void> saveTokens({required String accessToken, String? refreshToken}) async =>
      access = accessToken;
  @override
  Future<void> clear() async => access = null;
}

/// 서버가 정지된 사람에게 주는 403 — `ErrorBodyWriter` 의 모양.
http.Response _suspended() => http.Response.bytes(
      utf8.encode(jsonEncode({
        'error': {'code': 'ACCOUNT_SUSPENDED', 'message': _message},
      })),
      403,
      headers: {'content-type': 'application/json;charset=UTF-8'},
    );

/// `main.dart` 의 조립과 같다 — 정지 훅이 `AuthState.markSuspended` 로 이어진 인증 클라이언트.
AuthedClient _wire(MockClientHandler handler, _Tokens tokens) {
  final mock = MockClient(handler);
  final client = AuthedClient(
    inner: mock,
    baseUrl: _base,
    store: tokens,
    onAccountSuspended: (message) async => AuthState.markSuspended(message),
  );
  AuthState.configureForTest(
    tokenStore: tokens,
    repository: AuthRepositoryImpl(baseUrl: _base, plainClient: mock, authedClient: client),
  );
  return client;
}

Future<void> _pumpScreen(WidgetTester tester, {String? message = _message}) async {
  // 정지 안내는 문구가 길고 버튼이 아래에 붙는다. 실제 폰 크기로 그린다.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: SuspendedScreen(message: message)));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));
  tearDown(AuthState.resetForTest);

  group('정지 안내', () {
    testWidgets('서버 문구를 글자 그대로 보여 준다', (tester) async {
      await _pumpScreen(tester);

      expect(find.text(_message), findsOneWidget,
          reason: '풀리는 시각이 문구 안에 있다 — 앱이 다듬거나 자르면 그 시각이 사라진다');
    });

    testWidgets('서버 문구가 비어 오면 기본 문구를 보여 준다', (tester) async {
      await _pumpScreen(tester, message: '  ');

      expect(find.text(SuspendedScreen.fallbackMessage), findsOneWidget);
    });

    testWidgets('운영자 연락처를 보여 준다', (tester) async {
      await _pumpScreen(tester);

      expect(find.byType(OperatorContact), findsOneWidget);
      expect(find.text(OperatorContact.email), findsOneWidget);
    });

    testWidgets('로그아웃을 누르면 서버에 로그아웃을 보내고 정지에서 나간다', (tester) async {
      final seen = <String>[];
      final tokens = _Tokens();
      _wire((req) async {
        seen.add('${req.method} ${req.url.path}');
        return http.Response('', 204);
      }, tokens);
      AuthState.markSuspended(_message);
      await _pumpScreen(tester);

      await tester.tap(find.text('로그아웃'));
      await tester.pumpAndSettle();

      expect(seen, ['POST /auth/logout'], reason: '서버가 정지된 사람에게 연 두 길 중 하나다');
      expect(tokens.access, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });

    testWidgets('탈퇴를 누르면 탈퇴 화면이 열린다', (tester) async {
      await _pumpScreen(tester);

      await tester.tap(find.text('계정 삭제'));
      await tester.pumpAndSettle();

      expect(find.text('회원탈퇴'), findsOneWidget, reason: '탈퇴 화면의 제목');
      expect(find.text('정말로 탈퇴하기'), findsOneWidget);
    });
  });

  group('쓰는 도중에 정지되면', () {
    testWidgets('홈 위에 화면이 얹혀 있어도, 그 화면의 요청이 정지면 정지 안내만 남는다', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final client = _wire((req) async => _suspended(), _Tokens());
      AuthState.signInForTest(const AuthUser(id: 7, nickname: '보리아빠'));

      // 앱의 라우터와 같은 규칙(`authRedirect`)과 같은 신호(`AuthState.status`)를 쓴다.
      final router = GoRouter(
        initialLocation: homeRoute,
        refreshListenable: AuthState.status,
        redirect: (context, state) => authRedirect(
          status: AuthState.status.value,
          location: state.matchedLocation,
          sessionEnded: AuthState.sessionEnded,
          consented: true,
        ),
        routes: [
          GoRoute(path: homeRoute, builder: (_, __) => const _Home()),
          GoRoute(
            path: suspendedRoute,
            builder: (_, __) => SuspendedScreen(message: AuthState.suspensionMessage),
          ),
          GoRoute(path: loginRoute, builder: (_, __) => const Text('로그인 화면')),
          GoRoute(path: splashRoute, builder: (_, __) => const Text('스플래시')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      await tester.tap(find.text('채팅 열기'));
      await tester.pumpAndSettle();
      expect(find.text('채팅 화면'), findsOneWidget, reason: '전제: 홈 위에 화면이 얹혀 있다');

      // 얹힌 화면이 보낸 요청이 정지 응답을 받는다.
      final res = await client.getJson(Uri.parse('$_base/api/chat/rooms'));
      await tester.pumpAndSettle();

      expect(res.statusCode, 403);
      expect(find.text('채팅 화면'), findsNothing,
          reason: '얹힌 화면이 남으면 정지된 사람이 그 화면을 계속 쓴다');
      expect(find.byType(SuspendedScreen), findsOneWidget);
      expect(find.text(_message), findsOneWidget);
    });

    testWidgets('얹힌 화면이 사라지기 직전에 띄운 알림도 걷는다', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final client = _wire((req) async => _suspended(), _Tokens());
      AuthState.signInForTest(const AuthUser(id: 7, nickname: '보리아빠'));
      final router = GoRouter(
        initialLocation: homeRoute,
        refreshListenable: AuthState.status,
        redirect: (context, state) => authRedirect(
          status: AuthState.status.value,
          location: state.matchedLocation,
          consented: true,
        ),
        routes: [
          GoRoute(path: homeRoute, builder: (_, __) => const _Home()),
          GoRoute(
            path: suspendedRoute,
            builder: (_, __) => SuspendedScreen(message: AuthState.suspensionMessage),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('채팅 열기'));
      await tester.pumpAndSettle();

      // 산책 저장이 시뮬레이터에서 한 일과 같다 — 요청이 정지 응답을 받자, 그 화면은 403 을 연결 문제로
      // 읽고 알림을 띄웠다. 그 사이 정지 훅이 라우터를 움직였다.
      final res = await client.getJson(Uri.parse('$_base/api/dogs'));
      ScaffoldMessenger.of(tester.element(find.text('채팅 화면')))
          .showSnackBar(const SnackBar(content: Text('연결이 불안정해요 · 나중에 다시 보낼게요')));
      // 알림은 4초 동안 떠 있다. 그보다 짧게만 흘려서, 저절로 사라진 것과 걷은 것을 가른다.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(res.statusCode, 403);
      expect(find.byType(SuspendedScreen), findsOneWidget);
      expect(find.text('연결이 불안정해요 · 나중에 다시 보낼게요'), findsNothing,
          reason: '정지된 사람에게 "나중에 다시 보낼게요" 는 틀린 말이다');
    });
  });
}

/// 홈 자리. 버튼 하나가 채팅 화면을 `Navigator.push` 로 얹는다 — v2 화면이 열리는 방식 그대로다.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Center(child: Text('채팅 화면'))),
            )),
            child: const Text('채팅 열기'),
          ),
        ),
      );
}
