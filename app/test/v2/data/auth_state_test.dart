// AuthState — 앱 시작 시 토큰 검증 · isNew 온보딩 분기 · 로그아웃 (이슈 #12).
//
// 실제 네트워크를 타지 않는다. `package:http/testing.dart` 의 `MockClient` 가 요청을
// 전부 가로채고, 토큰 저장소는 손으로 만든 Fake 를 꽂는다 —
// `flutter_secure_storage` 는 플랫폼 채널이라 `flutter_test` 안에서는 쓰기가 던진다.
// (정책 #21)
//
// `AuthState` 가 저장소와 리포지토리를 `configureForTest` 로 받도록 만든 이유가 이것이다.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:heat_trip_flutter/core/net/auth_token_store.dart';
import 'package:heat_trip_flutter/v2/data/consent_gate.dart';
import 'package:heat_trip_flutter/v2/data/consent_repository.dart';
import 'package:heat_trip_flutter/v2/screens/settings/legal_document_screen.dart';
import 'package:heat_trip_flutter/core/net/authed_client.dart';
import 'package:heat_trip_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:heat_trip_flutter/v2/data/auth_state.dart';
import 'package:heat_trip_flutter/v2/data/session_traces.dart';

const _base = 'https://api.example.test';

/// 메모리 위의 토큰 저장소. 실저장소(`SecureTokenStore`)의 규칙만 흉내 낸다.
class _FakeTokenStore implements AuthTokenStore {
  String? access;
  String? refresh;
  int clearCount = 0;

  _FakeTokenStore({this.access, this.refresh});

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    access = accessToken;
    if (refreshToken != null && refreshToken.isNotEmpty) refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
    clearCount++;
  }
}

/// 계약 `User` 의 200 본문.
String _userJson({
  int id = 7,
  String? nickname = '보리아빠',
  String? provider = 'kakao',
}) => jsonEncode({
  'id': id,
  'email': 'bori@example.test',
  'name': '방보리',
  'nickname': nickname,
  'provider': provider,
  'imageUrl': null,
});

/// 한글이 든 본문은 charset 을 밝혀야 한다 — [http.Response] 는 content-type 에
/// charset 이 없으면 **latin1** 로 인코딩하고 한글에서 ArgumentError 를 던진다.
http.Response _json(String body, [int code = 200]) => http.Response(
      body,
      code,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// [handler] 를 태운 `AuthState` 를 세운다. 저장소도 함께 돌려준다.
_FakeTokenStore _install(
  MockClientHandler handler, {
  String? accessToken = 'stored-access-token',
  String? refreshToken,
}) {
  final store = _FakeTokenStore(access: accessToken, refresh: refreshToken);
  final mock = MockClient(handler);
  AuthState.configureForTest(
    tokenStore: store,
    repository: AuthRepositoryImpl(
      baseUrl: _base,
      plainClient: mock,
      authedClient: AuthedClient(inner: mock, baseUrl: _base, store: store),
    ),
  );
  return store;
}

/// [_install] 에 정지 훅까지 이은 것 — `main.dart` 의 조립과 같다(#831).
///
/// [_install] 의 클라이언트에는 훅이 없어서 `fetchMe` 의 `MeOutcome.suspended` 만으로 정지가 된다.
/// 이것은 실제 앱처럼 **훅이 먼저** 상태를 바꾸는 길을 잰다.
_FakeTokenStore _installWithHook(MockClientHandler handler) {
  final store = _FakeTokenStore(access: 'stored-access-token');
  final mock = MockClient(handler);
  AuthState.configureForTest(
    tokenStore: store,
    repository: AuthRepositoryImpl(
      baseUrl: _base,
      plainClient: mock,
      authedClient: AuthedClient(
        inner: mock,
        baseUrl: _base,
        store: store,
        onAccountSuspended: (message) async => AuthState.markSuspended(message),
      ),
    ),
  );
  return store;
}

/// 서버를 못 부르는 상황. 동의 게이트가 캐시로 떨어지게 한다.
class _DeadConsentServer implements ConsentRepository {
  @override
  Future<List<ServerConsent>> fetch() async => throw const ConsentFailure();
  @override
  Future<List<ServerConsent>> record(List<ConsentEntry> entries) async => throw const ConsentFailure();
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

/// [clear] 가 불린 순간에 무엇이 보였는지 적는 저장소 — #703 의 순서 검사용.
class _ClearWatchingStore extends _FakeTokenStore {
  final Future<void> Function() onClear;

  _ClearWatchingStore({required this.onClear}) : super(access: 'stored-access-token');

  @override
  Future<void> clear() async {
    await onClear();
    await super.clear();
  }
}

/// 지우라고 해도 안 지우는 저장소 — 키체인이 지우기를 거절했는데 플러그인이 그 오류를 삼킨 경우(#703).
class _UndeletableStore extends _FakeTokenStore {
  _UndeletableStore() : super(access: 'stale-access-token', refresh: 'stale-refresh-token');

  @override
  Future<void> clear() async => clearCount++;
}

/// 지우다 던지는 저장소.
class _ThrowingClearStore extends _FakeTokenStore {
  _ThrowingClearStore() : super(access: 'stale-access-token');

  @override
  Future<void> clear() async => throw StateError('키체인이 거절했다');
}

void main() {
  tearDown(AuthState.resetForTest);

  group('init() — 저장된 토큰을 서버에 물어본다', () {
    test('토큰이 없으면 서버에 묻지 않고 unauthenticated 다', () async {
      var calls = 0;
      _install((req) async {
        calls++;
        return http.Response('{}', 200);
      }, accessToken: null);

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.user, isNull);
      expect(calls, 0, reason: '토큰이 없는데 /auth/me 를 부를 이유가 없다');
    });

    test('빈 문자열 토큰도 "없음"으로 본다', () async {
      _install((req) async => http.Response('{}', 200), accessToken: '');

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });

    test('/auth/me 200 이면 authenticated 이고 id·provider·nickname 을 보관한다', () async {
      final seen = <http.Request>[];
      _install((req) async {
        seen.add(req);
        return _json(_userJson());
      });

      await AuthState.init();

      expect(seen.single.method, 'GET');
      expect(seen.single.url.path, '/auth/me');
      expect(AuthState.status.value, AuthStatus.authenticated);
      expect(AuthState.user!.id, 7);
      expect(AuthState.user!.provider, 'kakao');
      expect(AuthState.user!.nickname, '보리아빠');
    });

    test('서버가 폐기한 토큰(401)이고 갱신도 실패하면 unauthenticated 다', () async {
      // RT 가 없으므로 AuthedClient 는 갱신 자체를 시도하지 못하고 세션을 끝낸다.
      final store = _install(
        (req) async => http.Response('', 401),
        refreshToken: null,
      );

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.user, isNull);
      expect(store.access, isNull, reason: 'AuthedClient 가 죽은 토큰을 지웠어야 한다');
    });

    test('갱신도 401 이면 unauthenticated 다 — RT 가 있어도 마찬가지', () async {
      final store = _install(
        (req) async => http.Response('', 401),
        refreshToken: 'dead-refresh-token',
      );

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(store.refresh, isNull);
    });

    test('본문에 id 가 없으면(계약 위반) 로그인으로 치지 않는다', () async {
      _install((req) async => _json(jsonEncode({'nickname': '보리'})));

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });

    test('네트워크 오류로는 로그아웃시키지 않는다 — 토큰을 그대로 둔다', () async {
      // 비행기 모드로 앱을 켰다고 재로그인을 시키면 멀쩡한 토큰을 가진 사용자를 쫓아낸다.
      final store = _install((req) async => throw const SocketException('offline'));

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.authenticated);
      expect(AuthState.user, isNull, reason: '프로필은 못 받았다');
      expect(store.access, 'stored-access-token');
    });

    test('init() 가 끝나기 전까지 상태는 unknown 이다 — 스플래시 구간', () async {
      final gate = Completer<http.Response>();
      _install((req) async => gate.future);

      final pending = AuthState.init();
      await Future<void>.delayed(Duration.zero);

      expect(
        AuthState.status.value,
        AuthStatus.unknown,
        reason: '여기서 이미 확정돼 있으면 로그인 화면이 깜빡인다(완료 조건 7)',
      );

      gate.complete(_json(_userJson()));
      await pending;
      expect(AuthState.status.value, AuthStatus.authenticated);
    });
  });

  group('completeLogin() — isNew 온보딩 분기', () {
    test('isNew == true 면 onboarding 으로 확정된다', () async {
      _install((req) async => _json(_userJson()));

      await AuthState.completeLogin(isNew: true);

      expect(AuthState.status.value, AuthStatus.onboarding);
      expect(AuthState.user!.nickname, '보리아빠');
    });

    test('isNew == false 면 authenticated 로 확정된다', () async {
      _install((req) async => _json(_userJson()));

      await AuthState.completeLogin(isNew: false);

      expect(AuthState.status.value, AuthStatus.authenticated);
    });

    test('로그인 직후 401 이면 온보딩이 아니라 unauthenticated 다', () async {
      _install((req) async => http.Response('', 401));

      await AuthState.completeLogin(isNew: true);

      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });
  });

  group('logout() — 서버 폐기 + 로컬 삭제', () {
    test('POST /auth/logout 을 실제로 부른다', () async {
      final seen = <http.Request>[];
      final store = _install((req) async {
        seen.add(req);
        return http.Response('', 204);
      });
      AuthState.status.value = AuthStatus.authenticated;

      await AuthState.logout();

      expect(seen.single.method, 'POST');
      expect(seen.single.url.path, '/auth/logout');
      expect(
        seen.single.headers['Authorization'],
        'Bearer stored-access-token',
        reason: '서버는 이 헤더로 주체를 알아내 그 사용자의 RT 를 전부 폐기한다',
      );
      expect(store.access, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });

    test('서버 호출이 SocketException 으로 실패해도 로컬 토큰은 지워진다', () async {
      // 비행기 모드에서 로그아웃을 눌렀는데 토큰이 남아 있으면, 사용자는 로그아웃했다고
      // 믿는 채로 다음 실행에서 다시 로그인 상태가 된다.
      final store = _install(
        (req) async => throw const SocketException('airplane mode'),
        refreshToken: 'live-refresh-token',
      );
      AuthState.status.value = AuthStatus.authenticated;

      await AuthState.logout();

      expect(store.clearCount, greaterThan(0));
      expect(store.access, isNull);
      expect(store.refresh, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.user, isNull);
    });

    test('서버가 5xx 를 줘도 로컬 토큰은 지워진다', () async {
      final store = _install((req) async => http.Response('', 500));
      AuthState.status.value = AuthStatus.authenticated;

      await AuthState.logout();

      expect(store.access, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
    });
  });

  group('clearLocalSession() — 서버를 부르지 않는 정리(회원 탈퇴)', () {
    test('서버를 부르지 않는다 — 계정이 이미 지워졌으므로 /auth/logout 은 401 이다', () async {
      final seen = <http.Request>[];
      final store = _install((req) async {
        seen.add(req);
        return http.Response('', 204);
      });
      AuthState.status.value = AuthStatus.authenticated;

      await AuthState.clearLocalSession();

      expect(seen, isEmpty, reason: '탈퇴 뒤에는 부를 세션이 없다');
      expect(store.access, isNull);
      expect(store.refresh, isNull);
    });

    test('로그아웃하면 기기에 남은 앞사람의 흔적도 지운다 — 토큰만으로는 안 끝난다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        for (final key in sessionScopedKeys) key: '앞사람의 것',
        'intro_seen_v1': true,
      });
      _install((req) async => http.Response('', 204));
      AuthState.signInForTest(const AuthUser(id: 12, nickname: '나가는사람'));

      await AuthState.logout();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where(sessionScopedKeys.contains), isEmpty,
          reason: '동네 · 전송 대기 산책 · 끊긴 산책 · 알림 설정 셋 (#513)');
      expect(prefs.getBool('intro_seen_v1'), isTrue,
          reason: '소개를 본 것은 기기의 사실이다 — 무엇을 안 지우는지는 session_traces.dart 에 적혀 있다');
    });

    test('이 계정의 약관 동의도 지운다 — 같은 id 로 다시 온 사람에게 남으면 안 된다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      _install((req) async => http.Response('', 204));
      AuthState.signInForTest(const AuthUser(id: 11, nickname: '탈퇴자'));
      // 동의는 서버가 정본이고 기기는 캐시다(#190). 여기서 재는 것은 "탈퇴가 **캐시**를
      // 지우는가" 이므로, 캐시를 직접 심고 서버가 죽은 게이트로 읽는다 — 서버가 살아
      // 있으면 캐시와 무관하게 서버 답을 쓰기 때문이다.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(ConsentGate.keyFor(11),
          '{"TERMS":"${LegalDocument.terms.version}","PRIVACY":"${LegalDocument.privacy.version}","LOCATION":"${LegalDocument.location.version}"}');
      await prefs.setBool(ConsentGate.marketingKeyFor(11), true);
      final offline = ConsentGate(repository: _DeadConsentServer());
      expect(await offline.hasAgreed(11), isTrue);

      await AuthState.clearLocalSession();

      expect(await offline.hasAgreed(11), isFalse,
          reason: '남으면 그 사람은 약관을 본 적이 없는데 동의한 것이 된다');
      expect(await offline.marketingOptIn(11), isFalse);
    });

    test('상태도 함께 내린다 — 이게 없으면 로그인 화면이 홈으로 되튕긴다', () async {
      // 실제로 났던 결함이다. 화면이 저장소만 비우고 status 를 authenticated 로
      // 두면, authRedirect 가 로그인 화면 진입을 홈으로 돌려보낸다.
      _install((req) async => http.Response('', 204));
      AuthState.status.value = AuthStatus.authenticated;

      await AuthState.clearLocalSession();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.user, isNull);
      expect(
        AuthState.sessionEnded,
        isTrue,
        reason: '방금 세션이 끝난 사람이므로 로그인 화면을 띄워야 한다',
      );
    });
  });

  // `isGuest` 는 "누구인가", `hasNoToken` 은 "서버를 불러도 되는가" 다. 둘을 한 값으로
  // 쓰다가 #673 이 났다 — 소셜 왕복 중인 사람은 게스트가 아니지만 토큰도 없다.
  group('hasNoToken — 서버 호출 가드 (#673)', () {
    test('토큰이 없는 두 상태를 모두 센다 — 왕복 중이 게스트와 같은 편이다', () {
      for (final status in [AuthStatus.unauthenticated, AuthStatus.authenticating]) {
        AuthState.status.value = status;
        expect(AuthState.hasNoToken, isTrue, reason: '$status 에는 보낼 토큰이 없다');
      }
    });

    test('토큰이 있는 상태는 세지 않는다', () {
      for (final status in [AuthStatus.authenticated, AuthStatus.onboarding]) {
        AuthState.status.value = status;
        expect(AuthState.hasNoToken, isFalse, reason: '$status');
      }
    });

    test('unknown 은 세지 않는다 — 저장된 토큰이 있을 수 있다', () {
      // init() 이 그 토큰으로 /auth/me 를 부르는 중인 구간이다. 여기를 "토큰 없음" 으로
      // 치면 앱을 켤 때마다 홈 위젯이 한 번씩 건너뛴다.
      AuthState.status.value = AuthStatus.unknown;
      expect(AuthState.hasNoToken, isFalse);
    });

    test('게스트 판정은 그대로 좁다 — 왕복 중인 사람을 게스트라 부르지 않는다', () {
      AuthState.status.value = AuthStatus.authenticating;
      expect(AuthState.isGuest, isFalse,
          reason: '이 사람은 지금 로그인하는 중이지 둘러보는 중이 아니다');
      AuthState.status.value = AuthStatus.unauthenticated;
      expect(AuthState.isGuest, isTrue);
    });
  });

  group('AuthUser.fromJson', () {
    test('id 가 없으면 null — 계약이 required 로 못 박은 유일한 필드다', () {
      expect(AuthUser.fromJson({'nickname': '보리'}), isNull);
      expect(AuthUser.fromJson({'id': '7'}), isNull, reason: '문자열 id 는 계약 위반');
    });

    test('nullable 필드가 null 이어도 읽힌다 — 소셜 가입은 nickname 이 없을 수 있다', () {
      final user = AuthUser.fromJson({
        'id': 3,
        'nickname': null,
        'email': null,
        'provider': 'google',
      });

      expect(user!.id, 3);
      expect(user.nickname, isNull);
      expect(user.provider, 'google');
      expect(user.displayName, '이름 없는 계정');
    });

    test('공백뿐인 문자열은 없는 것으로 본다', () {
      final user = AuthUser.fromJson({'id': 1, 'nickname': '   '});
      expect(user!.nickname, isNull);
    });
  });

  // "로그인한 적 없음" 과 "방금 세션이 끝남" 을 라우터가 구분할 수 있어야
  // 폐기 토큰으로 앱을 켰을 때 홈이 아니라 로그인 화면이 뜬다(완료 조건 4·6).
  group('sessionEnded 신호', () {
    test('토큰이 아예 없는 시작은 신호를 켜지 않는다 — 둘러보기를 방해하지 않는다', () async {
      _install((req) async => http.Response('{}', 200), accessToken: null);

      await AuthState.init();

      expect(AuthState.sessionEnded, isFalse);
    });

    test('저장된 토큰이 401 로 거부되면 신호를 켠다', () async {
      _install((req) async => http.Response('', 401));

      await AuthState.init();

      expect(AuthState.sessionEnded, isTrue);
    });

    test('로그아웃도 신호를 켠다', () async {
      _install((req) async => http.Response('', 204));

      await AuthState.logout();

      expect(AuthState.sessionEnded, isTrue);
    });

    test('한 번 소비하면 꺼진다 — 로그인 화면을 닫을 때마다 끌려오면 안 된다', () async {
      _install((req) async => http.Response('', 204));
      await AuthState.logout();

      AuthState.consumeSessionEnded();

      expect(AuthState.sessionEnded, isFalse);
    });

    test('정상 로그인 시작은 신호를 켜지 않는다', () async {
      _install((req) async => _json(_userJson()));

      await AuthState.init();

      expect(AuthState.sessionEnded, isFalse);
    });
  });

  group('콜드 스타트가 멈추지 않는다 (#514)', () {
    test('서버가 응답을 안 주면 스플래시(unknown)에 머물지 않는다', () async {
      final store = _FakeTokenStore(access: 'stored-access-token');
      final dead = MockClient((_) => Completer<http.Response>().future);
      AuthState.configureForTest(
        tokenStore: store,
        repository: AuthRepositoryImpl(
          baseUrl: _base,
          authedClient: AuthedClient(inner: dead, baseUrl: _base, store: store),
          requestTimeout: const Duration(milliseconds: 30),
        ),
      );

      await AuthState.init();

      expect(AuthState.status.value, isNot(AuthStatus.unknown),
          reason: 'unknown 이면 라우터가 스플래시를 띄운 채 끝나지 않는다 — 재시도도 탈출구도 없다');
      expect(AuthState.status.value, AuthStatus.authenticated,
          reason: '네트워크 오류는 로그아웃이 아니다. 토큰을 두고 다음 요청의 401 에 맡긴다');
      expect(store.access, 'stored-access-token', reason: '상한에 걸렸다고 토큰을 지우지 않는다');
    });
  });

  group('세션 만료 훅 (#11 배선)', () {
    test('markSessionExpired 는 상태를 내리고 user 를 비운다', () async {
      _install((req) async => _json(_userJson()));
      await AuthState.init();
      expect(AuthState.user, isNotNull);

      await AuthState.markSessionExpired();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.user, isNull);
    });

    // 왕복 중에 들어온 401 은 "세션이 끝났다" 가 아니라 **아직 시작을 안 한 것**이다.
    // 여기서 상태를 내리면 라우터가 /home 을 /auth/login 페이지로 갈아 끼우고, 그 위에
    // Navigator.push 로 얹혀 있던 로그인 화면이 페이지와 함께 제거된다 — 돌아온 왕복은
    // completeLogin 에 닿지 못하고, 사용자는 한 번 더 눌러야 한다.
    test('왕복 중(authenticating)에는 아무것도 하지 않는다 (#673)', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        for (final key in sessionScopedKeys) key: '왕복 중인 사람의 것',
      });
      _install((req) async => _json(_userJson()));
      AuthState.beginAuthenticating();

      await AuthState.markSessionExpired();

      expect(AuthState.status.value, AuthStatus.authenticating,
          reason: '여기서 상태가 내려가면 로그인 화면이 페이지와 함께 사라진다');
      expect(AuthState.sessionEnded, isFalse,
          reason: '끝난 세션이 아니라 아직 시작 안 한 세션이다');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where(sessionScopedKeys.contains), isNotEmpty,
          reason: '지울 흔적도 없다 — 왕복 중에는 아직 아무 세션도 시작되지 않았다');
    });

    test('만료로 끝난 세션도 기기의 흔적을 지운다 — 세션이 끝나는 길이 로그아웃만은 아니다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        for (final key in sessionScopedKeys) key: '앞사람의 것',
      });
      _install((req) async => _json(_userJson()));
      await AuthState.init();

      await AuthState.markSessionExpired();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where(sessionScopedKeys.contains), isEmpty,
          reason: '만료된 세션의 동네·산책 초안·알림 설정이 남으면 다음에 로그인한 사람이 그것을 본다 (#513)');
    });
  });

  // 명세: docs/specs/account-suspension.md — AC-8 · AC-9 · AC-14 · AC-15 · AC-16 · AC-17.
  group('정지 (#831)', () {
    const message = '운영 정책 위반으로 이용이 정지된 계정입니다. 계정 삭제와 로그아웃만 할 수 있습니다.';

    /// 서버가 정지된 사람에게 주는 403 — `ErrorBodyWriter` 의 모양.
    http.Response suspendedResponse() => _json(
          jsonEncode({
            'error': {'code': 'ACCOUNT_SUSPENDED', 'message': message},
          }),
          403,
        );

    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('앱을 켤 때 /auth/me 가 정지면 홈이 아니라 정지다 — 서버 문구를 들고 있다', () async {
      final store = _install((req) async => suspendedResponse());

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.suspended,
          reason: '예전에는 이 403 을 네트워크 오류로 읽어 authenticated 로 뒀다 — 홈이 뜨고 요청마다 실패했다');
      expect(AuthState.suspensionMessage, message);
      expect(AuthState.sessionEnded, isFalse,
          reason: '세션은 끝나지 않았다 — 로그인 화면으로 보내면 다시 로그인해도 같은 답이 온다');
      expect(store.access, 'stored-access-token',
          reason: '토큰을 지우면 탈퇴를 부를 수 없다 — 서버는 정지된 사람에게 탈퇴를 연다');
    });

    test('훅이 이어진 실제 조립에서도 같다 — 훅이 먼저 정지로 두고, 켤 때의 확인은 그것을 덮지 않는다', () async {
      _installWithHook((req) async => suspendedResponse());

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.suspended);
      expect(AuthState.suspensionMessage, message);
    });

    test('정지된 계정으로 로그인하면 왕복 중이었어도 정지다 — 온보딩도 홈도 아니다', () async {
      _install((req) async => suspendedResponse());
      AuthState.beginAuthenticating();

      await AuthState.completeLogin(isNew: true);

      expect(AuthState.status.value, AuthStatus.suspended);
      expect(AuthState.suspensionMessage, message);
    });

    test('왕복 중에도 정지 훅은 바로 먹는다 — markSessionExpired 의 가드를 베끼지 않았다', () {
      AuthState.beginAuthenticating();

      AuthState.markSuspended(message);

      expect(AuthState.status.value, AuthStatus.suspended,
          reason: '정지는 로그인 직후의 GET /auth/me 에서 처음 드러난다 — 바로 왕복 중인 그때다');
    });

    test('기다리는 사이 다른 요청이 정지를 알리면, 켤 때의 확인이 그것을 덮어쓰지 않는다', () async {
      // /auth/me 는 서버 오류로 끝난다. 그 사이 다른 요청의 훅이 정지를 알렸다.
      _install((req) async {
        AuthState.markSuspended(message);
        return http.Response('', 503);
      });

      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.suspended,
          reason: '503 은 네트워크 오류 갈래라 authenticated 로 덮인다 — 그러면 정지된 사람에게 홈이 뜬다');
    });

    test('기다리는 사이 정지를 알면, 로그인 직후의 확인도 그것을 덮어쓰지 않는다', () async {
      _install((req) async {
        AuthState.markSuspended(message);
        return _json(_userJson());
      });
      AuthState.beginAuthenticating();

      await AuthState.completeLogin(isNew: false);

      expect(AuthState.status.value, AuthStatus.suspended);
    });

    test('정지를 여러 번 알려도 상태는 한 번만 바뀐다', () {
      AuthState.signInForTest(const AuthUser(id: 7));
      var changes = 0;
      void count() => changes++;
      AuthState.status.addListener(count);
      addTearDown(() => AuthState.status.removeListener(count));

      // 화면 하나가 보낸 요청 셋이 모두 정지 응답을 받았다.
      AuthState.markSuspended('첫 문구');
      AuthState.markSuspended('둘째 문구');
      AuthState.markSuspended('셋째 문구');

      expect(changes, 1);
      expect(AuthState.suspensionMessage, '첫 문구',
          reason: '두 번째부터는 아무 일도 없다 — 문구도 바뀌지 않는다');
    });

    test('로그아웃하면 정지에서 나간다 — 서버가 정지된 사람에게 연 길이다', () async {
      final seen = <String>[];
      final store = _install((req) async {
        seen.add('${req.method} ${req.url.path}');
        return http.Response('', 204);
      });
      AuthState.markSuspended(message);

      await AuthState.logout();

      expect(seen, ['POST /auth/logout']);
      expect(store.access, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.suspensionMessage, isNull);
      expect(AuthState.sessionEnded, isTrue, reason: '나간 사람에게 로그인 화면을 보여 준다');
    });

    test('탈퇴하면 정지에서 나간다', () async {
      final store = _install((req) async => http.Response('', 204));
      AuthState.markSuspended(message);

      // 탈퇴 화면이 DELETE /auth/me 가 끝난 뒤 부르는 정리다.
      await AuthState.clearLocalSession();

      expect(store.access, isNull);
      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.suspensionMessage, isNull);
      expect(AuthState.sessionEnded, isTrue);
    });

    test('세션이 만료되면 정지에서 나간다 — 토큰이 없으면 탈퇴도 못 한다', () async {
      _install((req) async => http.Response('', 204));
      AuthState.markSuspended(message);

      // AuthedClient 가 토큰을 지운 뒤 부르는 훅이다.
      await AuthState.markSessionExpired();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(AuthState.suspensionMessage, isNull);
      expect(AuthState.sessionEnded, isTrue,
          reason: '다시 로그인하면 서버가 또 정지라고 답하고, 그때 정지 안내로 다시 온다');
    });

    test('정지는 기기에 남지 않는다 — 다시 켜서 서버가 200 을 주면 로그인이다', () async {
      _install((req) async => suspendedResponse());
      await AuthState.init();
      expect(AuthState.status.value, AuthStatus.suspended);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty, reason: '정지를 기기에 적으면 풀린 뒤에도 남는다');

      // 앱을 다시 켠다. 그 사이 정지가 풀렸다.
      _install((req) async => _json(_userJson()));
      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.authenticated);
      expect(AuthState.suspensionMessage, isNull);
    });
  });

  // 이슈 #703 — 키체인은 앱을 지워도 남는다. SharedPreferences 는 함께 지워진다.
  group('forgetLoginIfFreshInstall() — 새로 깐 앱 (#703)', () {
    test('새로 깔렸으면(표식도 다른 값도 없음) 남은 토큰을 지우고 표식을 적는다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = _install((req) async => _json(_userJson()),
          refreshToken: 'stale-refresh-token');

      final forgot = await AuthState.forgetLoginIfFreshInstall();

      expect(forgot, isTrue);
      expect(store.access, isNull, reason: '키체인에 남은 예전 로그인이 다시 살아나면 안 된다');
      expect(store.refresh, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthState.installMarkerKey), isTrue);
    });

    test('표식이 있으면 토큰을 건드리지 않는다 — 이게 없으면 켤 때마다 로그아웃시키는 코드도 초록이다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{AuthState.installMarkerKey: true});
      final store = _install((req) async => _json(_userJson()));

      final forgot = await AuthState.forgetLoginIfFreshInstall();

      expect(forgot, isFalse);
      expect(store.access, 'stored-access-token');
      expect(store.clearCount, 0);
    });

    test('옛 버전에서 올라온 첫 실행은 지우지 않는다 — 표식은 없어도 다른 값이 있다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{'intro_seen_v1': true});
      final store = _install((req) async => _json(_userJson()));

      final forgot = await AuthState.forgetLoginIfFreshInstall();

      expect(forgot, isFalse);
      expect(store.access, 'stored-access-token', reason: '업데이트했다고 로그아웃시키면 안 된다');
      expect(store.clearCount, 0);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthState.installMarkerKey), isTrue,
          reason: '다음 실행부터는 표식으로 가른다');
    });

    test('표식은 토큰을 지운 뒤에 적는다 — 지우다 죽으면 다음 실행에 다시 지운다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      bool? markerWhileClearing;
      final store = _ClearWatchingStore(onClear: () async {
        final prefs = await SharedPreferences.getInstance();
        markerWhileClearing = prefs.getBool(AuthState.installMarkerKey) ?? false;
      });
      AuthState.configureForTest(tokenStore: store);

      await AuthState.forgetLoginIfFreshInstall();

      expect(markerWhileClearing, isFalse,
          reason: '표식을 먼저 적고 지우다 죽으면, 다음 실행은 표식을 보고 토큰을 그대로 둔다');
      expect(store.access, isNull);
    });

    test('새로 깐 앱을 켜면 서버에 묻지 않고 로그인 안 됨이다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      var calls = 0;
      _install((req) async {
        calls++;
        return _json(_userJson());
      });

      await AuthState.forgetLoginIfFreshInstall();
      await AuthState.init();

      expect(AuthState.status.value, AuthStatus.unauthenticated);
      expect(calls, 0, reason: '지운 토큰으로 /auth/me 를 부를 일이 없다');
    });

    test('저장소가 지우기를 삼켜 토큰이 남으면 표식을 미뤄 두고, 이번 실행은 그 토큰으로 로그인하지 않는다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = _UndeletableStore();
      var calls = 0;
      final mock = MockClient((req) async {
        calls++;
        return _json(_userJson());
      });
      AuthState.configureForTest(
        tokenStore: store,
        repository: AuthRepositoryImpl(
          baseUrl: _base,
          plainClient: mock,
          authedClient: AuthedClient(inner: mock, baseUrl: _base, store: store),
        ),
      );

      final wiped = await AuthState.forgetLoginIfFreshInstall();
      await AuthState.init();

      expect(wiped, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthState.installMarkerKey), isFalse,
          reason: 'true 로 적으면 남은 토큰이 다시는 안 지워진다');
      expect(AuthState.status.value, AuthStatus.unauthenticated,
          reason: '남은 토큰으로 예전 로그인이 되살아나면 안 된다');
      expect(calls, 0);
    });

    test('지난 실행에 못 지웠으면(표식 false) 그 사이 다른 값이 쌓였어도 다시 지운다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AuthState.installMarkerKey: false,
        'intro_seen_v1': true,
      });
      final store = _install((req) async => _json(_userJson()),
          refreshToken: 'stale-refresh-token');

      final wiped = await AuthState.forgetLoginIfFreshInstall();

      expect(wiped, isTrue);
      expect(store.access, isNull);
      expect(store.refresh, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthState.installMarkerKey), isTrue);
    });

    test('지우다 던져도 앱은 계속 뜨고, 표식은 false 로 남아 다음 실행에 다시 지운다', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      AuthState.configureForTest(tokenStore: _ThrowingClearStore());

      final wiped = await AuthState.forgetLoginIfFreshInstall();

      expect(wiped, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AuthState.installMarkerKey), isFalse);
    });
  });
}
