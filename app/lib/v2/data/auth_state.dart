// lib/v2/data/auth_state.dart
//
// 앱이 "지금 누가 로그인해 있는가" 를 아는 **단 하나의 자리** — 이슈 #12.
//
// ## 무엇이 문제였나
//
// 예전에는 `ValueNotifier<bool> loggedIn` 하나가 전부였고, 그 값은
// **저장된 토큰 문자열이 비어 있지 않은가** 로만 정해졌다. 거기서 파생된 것들:
//
//  1. 내가 누군지 모른다 — `GET /auth/me` 를 한 번도 부르지 않아 닉네임을 못 띄운다.
//  2. 서버가 폐기한 토큰을 들고도 `loggedIn = true` 다. 첫 API 호출에서 조용히 401.
//  3. 신규 가입인지 모른다 — 온보딩을 붙일 자리가 없다.
//  4. 로그아웃이 로컬 토큰만 지운다 — 서버의 refresh 토큰은 계속 살아 있다(#9).
//
// ## 상태 머신
//
//     unknown ──(토큰 있음 + /auth/me 200)──> authenticated
//        │                                        ▲
//        └──(토큰 없음 · 401 · 갱신 실패)──> unauthenticated
//                                                 │
//     unauthenticated ──(소셜 버튼 탭)──> authenticating
//     authenticating ──(성공 & isNew)──> onboarding ──(온보딩 완료)──> authenticated
//     authenticating ──(성공 & !isNew)──> authenticated
//     authenticating ──(취소·실패)──> unauthenticated
//     authenticated ──(로그아웃 · 세션 만료)──> unauthenticated
//
//     (어느 상태든) ──(403 ACCOUNT_SUSPENDED)──> suspended          (#831)
//     suspended ──(로그아웃 · 탈퇴 · 세션 만료)──> unauthenticated
//
// 정지에서 나가는 길은 서버가 연 둘(로그아웃·탈퇴)과 세션 만료뿐이다. 세션 만료는 토큰이 이미
// 지워진 뒤라 탈퇴조차 할 수 없으므로 로그인 화면으로 보낸다. **그 밖의 전이는 정지를 덮어쓰지
// 않는다** — 특히 [AuthState.init]·[AuthState.completeLogin] 은 `GET /auth/me` 를 기다리는 사이
// 정지를 알게 될 수 있다.
//
// [AuthStatus.unknown] 은 **스플래시 구간**이다. 이 상태가 없으면 앱이 로그인 화면을
// 한 프레임 보여줬다가 홈으로 튀는 깜빡임이 생긴다([init] 이 네트워크를 타기 때문이다).
//
// ## 왜 정적 클래스인가
//
// 화면 세 곳(`main.dart`·`me_screen.dart`·`login_screen.dart`)과 라우터가 같은 값을
// 본다. Provider 로 감싸면 라우터의 `redirect` 가 `BuildContext` 없이 상태를 읽을 수
// 없다. 대신 의존성(토큰 저장소·HTTP)은 [configureForTest] 로 갈아끼울 수 있게 두어
// 유닛 테스트가 플랫폼 채널 없이 돈다(정책 #21).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heat_trip_flutter/core/net/auth_token_store.dart';
import 'package:heat_trip_flutter/v2/data/consent_gate.dart';
import 'package:heat_trip_flutter/v2/data/session_traces.dart';
import 'package:heat_trip_flutter/features/auth/data/auth_repository_impl.dart';

/// 인증 상태 머신의 상태값.
enum AuthStatus {
  /// 앱 시작 직후. 저장된 토큰을 서버에 물어보는 중이다 — 스플래시를 띄운다.
  unknown,

  /// 로그인하지 않았다. **앱을 쓸 수 없다는 뜻이 아니다** — 공개 라우트는 그대로 돈다.
  unauthenticated,

  /// 소셜 로그인 왕복 중(외부 브라우저가 떠 있다).
  authenticating,

  /// 인증은 됐지만 신규 가입이라 온보딩이 남았다(`isNew == true`).
  onboarding,

  /// 서버가 확인해 준 로그인 상태. [AuthState.user] 가 채워져 있다.
  authenticated,

  /// 운영자가 이 계정을 정지했다 — 서버가 403 `ACCOUNT_SUSPENDED` 를 줬다(#831).
  ///
  /// 토큰은 멀쩡하다. 서버는 로그아웃과 탈퇴만 받는다. 라우터는 어느 경로든 정지 안내로 보내고,
  /// 정지 문구는 [AuthState.suspensionMessage] 에 있다. **기기에 저장하지 않는다** — 앱을 다시
  /// 켜면 서버에 다시 묻고, 그 사이 풀렸으면 그대로 들어간다.
  suspended,
}

/// 서버(`GET /auth/me`)가 알려준 나.
///
/// 계약 `User` 의 11개 필드 중 **앱이 실제로 쓰는 것만** 담는다. 전부 복사해 두면
/// 계약이 바뀔 때마다 여기도 따라 바뀌어야 하고, 쓰지 않는 필드는 낡아도 아무도 모른다.
@immutable
class AuthUser {
  /// `users.id`. 계약상 `User` 의 유일한 필수 필드다.
  final int id;

  /// 계정 출처(`local`·`kakao`·`google`…). 백필 전 옛 행은 null 일 수 있다.
  final String? provider;

  /// 표시용 이름. 소셜 가입 경로에서는 설정되지 않아 null 일 수 있다(#7).
  final String? nickname;

  /// 로그인 ID. 소셜 공급자가 주지 않으면 null 이다.
  final String? email;

  /// 프로필 이미지 URL.
  final String? imageUrl;

  const AuthUser({
    required this.id,
    this.provider,
    this.nickname,
    this.email,
    this.imageUrl,
  });

  /// `GET /auth/me` 의 200 본문을 읽는다. **`id` 가 없으면 null** — 계약이
  /// `required: [id]` 로 못 박은 이유가 이것이다. id 없는 사용자로는 아무것도 못 한다.
  ///
  /// 예외를 던지지 않는다. 계약과 다른 본문이 오면 "로그인 아님" 으로 다룬다.
  static AuthUser? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) return null;

    String? str(String key) {
      final v = json[key];
      return (v is String && v.trim().isNotEmpty) ? v : null;
    }

    return AuthUser(
      id: id,
      provider: str('provider'),
      nickname: str('nickname'),
      email: str('email'),
      imageUrl: str('imageUrl'),
    );
  }

  /// 화면에 띄울 이름. 닉네임이 없으면 이메일, 그것도 없으면 안내 문구.
  String get displayName => nickname ?? email ?? '이름 없는 계정';
}

/// 전역 인증 상태.
class AuthState {
  const AuthState._();

  /// 현재 상태. 라우터의 `refreshListenable` 이 이것을 듣는다.
  static final ValueNotifier<AuthStatus> status =
      ValueNotifier<AuthStatus>(AuthStatus.unknown);

  static AuthUser? _user;

  static bool _sessionEnded = false;

  /// **방금** 세션이 끝났는가 — 로그아웃했거나, 저장된 토큰이 서버에서 거부됐거나(#11).
  ///
  /// ## 왜 이 플래그가 따로 필요한가
  ///
  /// "로그인한 적 없는 사람" 과 "방금 로그아웃당한 사람" 은 같은
  /// [AuthStatus.unauthenticated] 지만 보여 줘야 할 화면이 다르다.
  ///
  ///  - 전자는 그냥 둘러보게 둔다. 지도를 보다가 로그인 화면으로 튕기면 앱이 고장 난 것이다.
  ///  - 후자는 **로그인 화면을 보여 줘야 한다.** 폐기된 토큰으로 앱을 켰는데 아무 일도
  ///    없었다는 듯 홈이 뜨면, 사용자는 자기가 로그아웃됐다는 사실 자체를 모른다.
  ///
  /// 라우터가 한 번 읽고 [consumeSessionEnded] 로 지운다 — 1회성 신호다.
  static bool get sessionEnded => _sessionEnded;

  /// 신호를 소비한다. 지우지 않으면 로그인 화면을 닫을 때마다 다시 끌려온다.
  static void consumeSessionEnded() => _sessionEnded = false;

  /// 서버가 확인해 준 사용자. [AuthStatus.authenticated]·[AuthStatus.onboarding]
  /// 일 때 채워져 있다.
  ///
  /// 쓰는 도중에 정지되면([AuthStatus.suspended]) 그대로 남는다. 로그아웃·탈퇴가
  /// [clearLocalSession] 에서 그 사람의 동의 기록을 지울 때 쓴다. 앱을 켤 때 정지를 알았으면
  /// `GET /auth/me` 가 막혀서 비어 있다.
  static AuthUser? get user => _user;

  static String? _suspensionMessage;

  /// 정지 문구 — 서버가 준 그대로. [AuthStatus.suspended] 일 때만 non-null 이다.
  ///
  /// 기간 정지면 풀리는 한국 시각이 그 안에 있다. 서버가 빈 문구를 주면 빈 문자열이고,
  /// 화면이 기본 문구로 메운다.
  static String? get suspensionMessage => _suspensionMessage;

  /// [user] 의 내용이 바뀐 횟수 — 이슈 #665.
  ///
  /// ## 왜 [status] 로는 안 되나
  ///
  /// 표시 이름을 바꿔도 **상태는 그대로 `authenticated`** 다. 화면들은 [status] 를
  /// 듣고 있으므로 `_user` 만 갈아 끼우면 아무도 다시 그리지 않는다 — 저장은 됐는데
  /// 프로필과 홈은 옛 이름을 계속 보여 준다.
  ///
  /// 상태 머신을 흔들어 알리는 방법(예: 잠깐 다른 값으로 바꿨다 되돌리기)은 라우터의
  /// `refreshListenable` 이 그것을 로그인 전이로 읽는다. 그래서 **내용이 바뀌었다** 는
  /// 신호만 따로 둔다. 듣는 쪽은 [status] 와 이것을 함께 듣는다.
  static final ValueNotifier<int> userRev = ValueNotifier<int>(0);

  /// `PUT /auth/me` 200 의 본문으로 나를 갈아 끼운다 — 이슈 #665.
  ///
  /// **서버 응답만 받는다.** 화면이 입력한 값을 그대로 넣으면, 서버가 다듬은 값
  /// (`trim`·잘림)과 앱이 보여 주는 값이 갈린다. 계약과 다른 본문이면 아무것도 안 바꾸고
  /// `false` 를 준다 — 반쯤 비운 `user` 로 만들면 로그인 자체가 풀린 것처럼 보인다.
  ///
  /// 상태 전이는 없다. 로그인해 있지 않을 때 부르면 아무 일도 안 일어난다.
  static bool applyUpdatedUser(Map<String, dynamic> json) {
    if (_user == null) return false;
    final updated = AuthUser.fromJson(json);
    if (updated == null || updated.id != _user!.id) return false;
    _user = updated;
    userRev.value++;
    return true;
  }

  /// 로그인 왕복이 <b>끝날 때까지</b> 기다린다.
  ///
  /// ## 왜 필요한가
  ///
  /// `login_screen` 은 **pop 을 먼저 하고** 그 뒤에 `await AuthState.completeLogin(...)`
  /// 을 부른다. 그래서 `await navigator.push(LoginScreen())` 이 풀리는 순간의
  /// [isAuthenticated] 는 아직 `false` 다 — 로그인에 성공했는데도.
  ///
  /// 로그인을 마치고 돌아온 사람에게 아무 일도 안 일어나는 것이 그 증상이다.
  /// `start_walk` 와 `writePost` 가 둘 다 그 자리에서 판정한다.
  ///
  /// [AuthStatus.authenticating] 이 아닐 때까지만 기다린다. 그 상태는
  /// `beginAuthenticating()` 이 켜고 `completeLogin`/`cancelAuthenticating` 이 끈다.
  /// 상한을 두는 이유는 외부 브라우저가 안 돌아오는 경우가 있어서다 — 그때는
  /// 기다리다 포기하고 "로그인 안 됨" 으로 읽는 것이 맞다.
  static Future<void> settle({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (status.value != AuthStatus.authenticating) return;

    final done = Completer<void>();
    void listener() {
      if (status.value != AuthStatus.authenticating && !done.isCompleted) {
        done.complete();
      }
    }

    status.addListener(listener);
    try {
      await done.future.timeout(timeout, onTimeout: () {});
    } finally {
      status.removeListener(listener);
    }
  }

  /// 보호된 라우트를 열어도 되는가.
  ///
  /// **온보딩 중은 포함하지 않는다** — 인증은 됐지만 아직 프로필이 없어서, 보호
  /// 라우트를 열어 주면 반쯤 빈 화면을 보게 된다. 라우터가 온보딩에 붙잡아 둔다.
  static bool get isAuthenticated => status.value == AuthStatus.authenticated;

  /// 로그인한 적 없는 사람("그냥 둘러보기")인가. `unknown`(확인 중)·`authenticating` 은 아니다.
  ///
  /// **"누구인가" 를 묻는 값이다.** "서버를 불러도 되는가" 는 [hasNoToken] 이
  /// 답한다 — 둘을 한 값으로 쓰다가 #673 이 났다. 화면에 게스트용 문구를 그릴지,
  /// 계정이 있어야 하는 줄(회원 탈퇴 같은 것)을 감출지를 정할 때만 이걸 본다.
  static bool get isGuest => status.value == AuthStatus.unauthenticated;

  /// 지금 서버를 부르면 **토큰 없이** 부르게 되는가. 서버 호출 앞의 가드는 이걸 본다.
  ///
  /// ## 왜 [isGuest] 와 따로 두는가 — 이슈 #673
  ///
  /// 게스트에게 서버를 부르면 401 이 돌아오고 화면은 그것을 "다시 로그인해 주세요" 로
  /// 그린다 — 로그인한 적 없는 사람에게 할 말이 아니다(#324). 그래서 가드가 생겼는데,
  /// 그 가드가 [isGuest] 하나뿐이라 **소셜 왕복 중([AuthStatus.authenticating])을 놓쳤다.**
  /// 그때도 토큰은 없다. 왕복 중인 사람은 게스트가 아니므로 가드가 열렸고, 소셜 버튼을
  /// 누른 그 순간 홈 위젯들이(상태 알림을 듣고 다시 읽는다) 토큰 없이 `/api/**` 를 불렀다.
  /// 그 401 이 `AuthedClient` → [markSessionExpired] 로 이어져 라우터가 `/home` 을
  /// `/auth/login` 페이지로 갈아 끼웠고, `/home` 위에 `Navigator.push` 로 얹혀 있던
  /// **로그인 화면이 페이지와 함께 제거됐다.** 왕복이 끝나 돌아온 `_login` 은
  /// `if (!mounted) return;` 에서 끝나 [completeLogin] 이 한 번도 안 불렸다.
  ///
  /// **[AuthStatus.unknown] 은 넣지 않는다.** 그 구간은 저장된 토큰이 **있을 수 있고**
  /// ([init] 이 그것으로 `/auth/me` 를 부르는 중이다), 라우터가 스플래시에 붙잡아 두므로
  /// 이 가드를 보는 홈 위젯이 애초에 트리에 없다.
  static bool get hasNoToken =>
      status.value == AuthStatus.unauthenticated ||
      status.value == AuthStatus.authenticating;

  // ── 의존성 (테스트에서 교체) ─────────────────────────────────────────────

  static AuthTokenStore? _tokenStore;
  static AuthRepositoryImpl? _repository;

  static AuthTokenStore get _store => _tokenStore ??= SecureAuthTokenStore();
  static AuthRepositoryImpl get _repo => _repository ??= AuthRepositoryImpl();

  /// 유닛 테스트에서 토큰 저장소와 HTTP 를 갈아끼운다.
  ///
  /// 실기기 저장소(`flutter_secure_storage`)는 플랫폼 채널이라 `flutter_test`
  /// 안에서 쓰기가 던진다. 이 자리가 없으면 [init]·[logout] 을 테스트할 수 없다.
  @visibleForTesting
  static void configureForTest({
    AuthTokenStore? tokenStore,
    AuthRepositoryImpl? repository,
  }) {
    _tokenStore = tokenStore;
    _repository = repository;
  }

  /// 로그인한 것처럼 만든다. **테스트 전용.**
  ///
  /// 서버 왕복 없이 "이 사람으로 로그인해 있다" 를 만들 방법이 없어서 둔다. 채팅 첫 진입
  /// 동의(#82)처럼 <b>누구의 동의인가</b>가 화면 흐름을 가르는 자리를 테스트하려면 필요하다.
  ///
  /// 끝나면 [resetForTest] 로 지워라 — 정적 상태라 다음 테스트로 샌다.
  @visibleForTesting
  static void signInForTest(AuthUser user) {
    _user = user;
    status.value = AuthStatus.authenticated;
  }

  /// 테스트 간 상태 누수를 막는다. 정적 상태를 쓰는 대가다.
  @visibleForTesting
  static void resetForTest() {
    _tokenStore = null;
    _repository = null;
    _user = null;
    _sessionEnded = false;
    _suspensionMessage = null;
    _storedLoginUntrusted = false;
    userRev.value = 0;
    status.value = AuthStatus.unknown;
  }

  // ── 앱 시작 ────────────────────────────────────────────────────────────

  /// 이 기기에 앱이 깔려 있다는 표식 — 이슈 #703. SharedPreferences 에 둔다.
  @visibleForTesting
  static const String installMarkerKey = 'install_marker_v1';

  /// 앱을 새로 깔았으면 보안 저장소에 남은 토큰을 지운다 — 이슈 #703.
  ///
  /// ## 왜
  ///
  /// 토큰은 보안 저장소에 있고, iOS 에서 그것은 키체인이다. **키체인은 앱을 지워도 남는다.**
  /// 그래서 앱을 지웠다 다시 깔면 첫 실행부터 예전 로그인이 살아난다. 앱을 지우는 것은 보통
  /// "이 기기에서 지운다" 는 뜻이다 — 중고로 넘긴 폰에서는 앞사람의 계정이 열린다.
  ///
  /// SharedPreferences 는 앱과 함께 지워진다. 그래서 **SharedPreferences 가 텅 비었으면** "새로
  /// 깔렸다" 로 읽는다. 첫 실행이 끝나면 [installMarkerKey] 가 남으므로 다음부터는 비어 있지 않다.
  ///
  /// ## 옛 버전에서 올라온 사람은 지우지 않는다
  ///
  /// 표식만 보면 안 된다. 표식을 모르는 옛 버전에서 이 버전으로 올라온 첫 실행에도 표식이 없다.
  /// 그 사람을 로그아웃시키면 안 된다. 둘을 가르는 것은 SharedPreferences 에 **값이 하나라도
  /// 있는가** 다. 새로 깐 앱의 첫 실행에는 아무 값도 없다. 로그인했던 사람에게는 로그인 약관
  /// 체크 · 동의 기록 · 소개를 본 기록 같은 값이 남아 있다.
  ///
  /// ## 순서
  ///
  /// - 앱을 켤 때 **무엇보다 먼저** 부른다. 다른 코드가 SharedPreferences 에 먼저 쓰면, 새로 깐
  ///   앱도 옛 버전에서 올라온 것처럼 보인다. 옛 평문 토큰 옮기기(`migrateLegacyToken`)와
  ///   [init] 보다도 앞이다.
  /// - 표식은 토큰을 지운 **뒤에** 적는다. 지우는 사이에 앱이 죽으면 다음 실행에 다시 지운다.
  ///
  /// ## 못 지웠을 때
  ///
  /// 보안 저장소는 지우기 실패를 삼킨다. 그래서 지운 뒤 **다시 읽어 본다.** 남아 있으면 표식을
  /// `false`(아직 못 지움)로 적어 다음 실행에 다시 지우고, 이번 실행의 [init] 은 그 토큰으로
  /// 로그인하지 않는다.
  ///
  /// 정말 지웠으면 true. SharedPreferences 를 못 열면 아무것도 안 하고 false — 이것 때문에 앱이
  /// 안 켜지면 안 된다.
  static Future<bool> forgetLoginIfFreshInstall() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      // 저장소를 못 열면 새로 깔렸는지 가를 수 없다. 그래도 앱은 켜져야 한다.
      if (kDebugMode) {
        debugPrint('[AuthState] 새로 깔렸는지 보다 실패: ${e.runtimeType}');
      }
      return false;
    }

    final marker = prefs.getBool(installMarkerKey);
    if (marker == true) return false;
    if (marker == null && prefs.getKeys().isNotEmpty) {
      // 옛 버전에서 올라왔다(다른 값이 있다). 표식을 지금 적어 둔다 — 옛 버전의 값이 나중에 모두
      // 지워져도(옛 평문 토큰 옮기기가 자기 값을 지운다) 다음 실행이 새로 깐 앱으로 오해하지 않게.
      await _writeInstallMarker(prefs, true);
      return false;
    }

    // 새로 깔렸다(텅 비었다) — 또는 지난 실행에 지우다 실패했다(표식이 false).
    final wiped = await _wipeStoredLogin();
    // 못 지웠으면 표식을 false 로 적는다. 그 사이 다른 값이 쌓여 SharedPreferences 가 비지 않아도,
    // 다음 실행이 이 false 를 보고 다시 지운다.
    await _writeInstallMarker(prefs, wiped);
    _storedLoginUntrusted = !wiped;
    return wiped;
  }

  /// 새로 깐 앱인데 남은 토큰을 지우지 못했다 — 이번 실행은 그 토큰으로 로그인하지 않는다([init]).
  static bool _storedLoginUntrusted = false;

  /// 보안 저장소를 비우고 **정말 비었는지 다시 읽어 본다.** 보안 저장소는 지우기 실패를 삼키므로
  /// (`SecureTokenStore.delete`) 지웠다고 믿고 넘어가면, 남은 토큰이 표식에 가려 다시는 안 지워진다.
  static Future<bool> _wipeStoredLogin() async {
    try {
      await _store.clear();
      final access = await _store.readAccessToken();
      final refresh = await _store.readRefreshToken();
      return (access == null || access.isEmpty) && (refresh == null || refresh.isEmpty);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AuthState] 남은 로그인 지우기 실패: ${e.runtimeType}');
      }
      return false;
    }
  }

  static Future<void> _writeInstallMarker(SharedPreferences prefs, bool done) async {
    try {
      await prefs.setBool(installMarkerKey, done);
    } catch (e) {
      // 못 적으면 다음 실행이 다시 본다. 앱이 안 켜지는 것보다 낫다.
      if (kDebugMode) {
        debugPrint('[AuthState] 설치 표식 쓰기 실패: ${e.runtimeType}');
      }
    }
  }

  /// 저장된 토큰으로 **서버에 물어봐서** 상태를 확정한다.
  ///
  /// 세 갈래다.
  ///  - 토큰 없음 → [AuthStatus.unauthenticated]
  ///  - `GET /auth/me` 200 → [AuthStatus.authenticated] (+ [user] 보관)
  ///  - 401 (그리고 `AuthedClient` 의 갱신도 실패) → [AuthStatus.unauthenticated]
  ///
  /// **토큰 문자열의 존재만 보고 로그인으로 치지 않는다.** 그렇게 하면 서버가 폐기한
  /// 토큰을 들고도 홈으로 들어가고, 첫 API 호출에서 조용히 실패한다(완료 조건 4·11).
  ///
  /// 네트워크 오류는 예외다 — 로그아웃시키지 **않는다.** 비행기 모드로 앱을 켰다고
  /// 재로그인을 시키면 토큰이 멀쩡한데도 사용자를 쫓아내는 셈이다. 토큰을 그대로 두고
  /// [AuthStatus.authenticated] 로 두되 [user] 는 비워 둔다 — 그 토큰이 실제로 죽었다면
  /// 다음 요청의 401 이 `AuthedClient` 를 통해 [markSessionExpired] 로 이어진다.
  static Future<void> init() async {
    status.value = AuthStatus.unknown;
    _user = null;
    _suspensionMessage = null;

    final token = await _store.readAccessToken();
    // 새로 깐 앱인데 남은 토큰을 못 지웠으면(#703) 그 토큰을 믿지 않는다 — 예전 로그인이 되살아난다.
    if (_storedLoginUntrusted || token == null || token.isEmpty) {
      status.value = AuthStatus.unauthenticated;
      return;
    }

    final me = await _repo.fetchMe();
    // 기다리는 사이 정지를 알았으면 그대로 둔다(#831). 이 요청의 403 이 `AuthedClient` 의 훅으로
    // 먼저 들어왔을 수도, 다른 요청이 알렸을 수도 있다. 어느 쪽이든 아래의 '로그인됨' 이 그것을
    // 덮으면 정지된 사람에게 홈이 뜬다.
    if (status.value == AuthStatus.suspended) return;
    switch (me.outcome) {
      case MeOutcome.ok:
        _user = AuthUser.fromJson(me.user!);
        // id 없는 본문은 계약 위반이다. 로그인으로 치지 않는다.
        status.value =
            _user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
      case MeOutcome.unauthorized:
        // 토큰은 AuthedClient 가 이미 지웠다(_endSession). 여기서는 상태만 맞춘다.
        //
        // **토큰을 들고 시작했는데 거부당했다** — 이 사람은 로그인해 있다고 믿고 있다.
        // 아무 일 없다는 듯 홈을 띄우면 자기가 로그아웃됐다는 사실 자체를 모른다.
        // 라우터가 이 신호를 보고 로그인 화면으로 보낸다(완료 조건 4).
        _sessionEnded = true;
        status.value = AuthStatus.unauthenticated;
      case MeOutcome.networkError:
        status.value = AuthStatus.authenticated;
      case MeOutcome.suspended:
        // 훅이 이어져 있지 않은 클라이언트여도 여기서 정지가 된다 — 판정이 응답 하나로 끝난다.
        markSuspended(me.suspensionMessage ?? '');
    }
  }

  // ── 로그인 ─────────────────────────────────────────────────────────────

  /// 외부 브라우저를 여는 순간. 화면이 "진행 중" 을 그릴 수 있게 한다.
  static void beginAuthenticating() =>
      status.value = AuthStatus.authenticating;

  /// 로그인이 성공해 토큰이 저장된 **뒤에** 부른다.
  ///
  /// `GET /auth/me` 로 나를 확정하고, [isNew] 면 온보딩으로 보낸다.
  /// [isNew] 는 로그인 응답(`AuthTokens.isNew`)에서 온다 — 이메일 로그인은
  /// `POST /auth/login`, 소셜은 1회용 코드 교환(`POST /auth/oauth/{provider}/callback`)의
  /// 응답이다(#14). **프로필의 영속 속성이 아니라 1회성 이벤트**다.
  ///
  /// #14 이전에는 소셜 경로에 이 값을 실어 나를 채널이 없어(딥링크는 토큰만 실었다)
  /// 소셜 신규 가입자가 온보딩으로 가지 못했다.
  static Future<void> completeLogin({required bool isNew}) async {
    final me = await _repo.fetchMe();
    // 정지된 계정으로 로그인하면 정지가 **바로 여기서** 처음 드러난다(#831). 기다리는 사이 이미
    // 정지가 됐으면 온보딩·홈으로 덮지 않는다 — [init] 과 같은 이유다.
    if (status.value == AuthStatus.suspended) return;
    if (me.outcome == MeOutcome.suspended) {
      markSuspended(me.suspensionMessage ?? '');
      return;
    }
    if (me.outcome == MeOutcome.unauthorized) {
      status.value = AuthStatus.unauthenticated;
      return;
    }
    if (me.outcome == MeOutcome.ok) {
      _user = AuthUser.fromJson(me.user!);
    }
    // 네트워크 오류로 프로필을 못 받아도 로그인 자체는 성립한다 — 토큰은 방금 받았다.
    status.value = isNew ? AuthStatus.onboarding : AuthStatus.authenticated;
  }

  /// 로그인 왕복이 취소되거나 실패했을 때. [AuthStatus.authenticating] 을 되돌린다.
  static void cancelAuthenticating() {
    if (status.value == AuthStatus.authenticating) {
      status.value = AuthStatus.unauthenticated;
    }
  }

  /// 온보딩(반려동물 프로필 등록)을 마쳤다.
  static void completeOnboarding() {
    if (status.value == AuthStatus.onboarding) {
      status.value = AuthStatus.authenticated;
    }
  }

  // ── 로그아웃 ───────────────────────────────────────────────────────────

  /// `POST /auth/logout` 으로 **서버측 세션(전 기기)을 폐기**하고 로컬 토큰을 지운다.
  ///
  /// > ⚠️ **로컬 삭제는 서버 응답 성공 분기 안에 있으면 안 된다.**(완료 조건 12)
  /// > 비행기 모드에서 로그아웃 버튼을 눌렀는데 토큰이 남아 있으면, 사용자는
  /// > 로그아웃했다고 믿는 채로 다음 실행에서 다시 로그인 상태가 된다.
  /// > 서버 호출은 "해 보고 안 되면 만다" 이고, 로컬 삭제는 **무조건**이다.
  ///
  /// 서버 폐기가 실패한 경우 그 기기의 refresh 토큰은 서버에 남지만 앱에서는
  /// 지워졌으므로 쓸 수 없고, 14일 뒤 만료된다(계약 `POST /auth/logout` 주석).
  static Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (e) {
      // 네트워크 없음·5xx 어느 쪽이든 사용자는 나가야 한다. 삼키고 계속한다.
      if (kDebugMode) {
        debugPrint('[AuthState] 서버 로그아웃 실패(로컬은 계속 지운다): ${e.runtimeType}');
      }
    }

    await clearLocalSession();
  }

  /// 서버를 부르지 않고 **로컬 세션만** 지운다.
  ///
  /// 서버측 세션이 이미 없는 경우에만 쓴다 — 지금은 회원 탈퇴 한 곳뿐이다
  /// (계정이 지워졌으므로 `POST /auth/logout` 은 401 이다).
  ///
  /// > ⚠️ **토큰 저장소를 화면에서 직접 비우지 마라.** 그렇게 하면 토큰은
  /// > 없는데 [status] 는 `authenticated` 로 남는 상태가 만들어지고,
  /// > `authRedirect` 가 그 상태에서 로그인 화면 진입을 홈으로 되튕긴다 —
  /// > 사용자는 로그아웃 버튼을 눌렀는데 계속 로그인된 것처럼 보인다.
  /// > 이 함정을 구조적으로 막기 위해 `TokenStorage.clearToken()` 은
  /// > **삭제했다**(#12). 지우는 경로는 이 파일 하나다.
  static Future<void> clearLocalSession() async {
    // 이 계정의 약관 동의도 함께 지운다 — 안 지우면 같은 기기에서 탈퇴했다가 같은
    // id 로 다시 만든 사람에게 앞사람의 동의가 적용된다. 그 사람은 약관을 본 적이
    // 없는데 동의한 것이 된다. (#180)
    final leaving = _user;
    if (leaving != null) await const ConsentGate().clear(leaving.id);

    await _store.clear();
    await clearSessionTraces();
    _user = null;
    _suspensionMessage = null;
    _sessionEnded = true;
    status.value = AuthStatus.unauthenticated;
  }

  /// `AuthedClient` 가 갱신에 실패했을 때 부르는 훅(#11). 토큰은 그쪽이 이미 지웠다.
  ///
  /// 기기에 남은 흔적은 **여기서도** 지운다 — 세션이 끝나는 길이 로그아웃만은 아니다.
  /// 만료로 끝난 세션의 동네·산책 초안·예약 알림이 남으면, 다음에 로그인한 사람이
  /// 그것을 본다(#513).
  static Future<void> markSessionExpired() async {
    // 로그인 왕복 한가운데서 들어온 401 은 "세션이 끝났다" 가 아니라 **아직 시작을
    // 안 한 것**이다(#673). 여기서 상태를 내리면 라우터가 `/home` 을 `/auth/login`
    // 페이지로 갈아 끼우고, 그 위에 `Navigator.push` 로 얹혀 있던 로그인 화면이
    // 페이지와 함께 제거된다 — 돌아온 왕복은 [completeLogin] 에 닿지 못한다.
    //
    // 지울 흔적도 없다. 왕복 중에는 아직 아무 세션도 시작되지 않았다.
    if (status.value == AuthStatus.authenticating) return;

    // 정지 중이어도 나간다(#831). 토큰은 `AuthedClient` 가 이미 지웠다 — 정지 안내에 남겨 두면
    // 탈퇴 버튼이 부를 토큰이 없다. 다시 로그인하면 서버가 또 정지라고 답하고, 그때 다시 온다.
    await clearSessionTraces();
    _user = null;
    _suspensionMessage = null;
    _sessionEnded = true;
    status.value = AuthStatus.unauthenticated;
  }

  // ── 정지 ───────────────────────────────────────────────────────────────

  /// 서버가 이 계정을 정지했다고 답했다(403 `ACCOUNT_SUSPENDED`) — 이슈 #831.
  ///
  /// `AuthedClient.onAccountSuspended` 가 정지 응답마다 이것을 부른다. 화면 하나가 요청을 여럿
  /// 보내므로 여러 번 불린다. **두 번째부터는 아무 일도 없다** — 문구도 처음 것을 둔다.
  ///
  /// ## [markSessionExpired] 를 베끼지 않는 이유
  ///
  /// 그 함수는 로그인 왕복 중([AuthStatus.authenticating])이면 아무것도 안 한다. 정지는 **바로
  /// 그 순간**(로그인 직후의 `GET /auth/me`)에 처음 드러난다. 그래서 여기는 어느 상태에서든
  /// 정지로 간다.
  ///
  /// 기기의 흔적(토큰·동네·초안)은 지우지 않는다. 세션은 아직 살아 있고, 나가는 길(로그아웃·탈퇴)이
  /// [clearLocalSession] 에서 지운다. 정지 자체도 기기에 적지 않는다.
  static void markSuspended(String message) {
    if (status.value == AuthStatus.suspended) return;
    _suspensionMessage = message;
    status.value = AuthStatus.suspended;
  }
}
