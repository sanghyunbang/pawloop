// lib/main.dart
//
// 목적
// - 전역 DI(MultiProvider)로 MediaApiClient/MediaRepository를 주입.
// - 인증 헤더 부착과 401 자동 갱신은 AuthedClient 한 곳에서 한다 (#11). [①]
// - 에러 핸들링(Widget build, 플랫폼, 비동기) 기본 설정.
//
// 필수 포인트
// - --dart-define=API_BASE=... (또는 API_BASE_URL)로 baseUrl 지정 가능. [②]
// - Provider를 사용하는 모든 화면(AvatarPicker/MediaRepository 등)이 의존성을 해결하게 됨. [③]

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:provider/provider.dart';

// go_router 설정
import 'package:heat_trip_flutter/app/app_router.dart';
import 'package:heat_trip_flutter/core/config/env.dart';
import 'package:heat_trip_flutter/core/localization.dart';
import 'package:heat_trip_flutter/core/net/authed_client.dart';
// 기본 테마
import 'package:heat_trip_flutter/core/theme/theme.dart';

// ★ shared/media 배럴 (models, picker, api client, repository, widgets 포함)
import 'package:heat_trip_flutter/shared/media/media.dart';
// ★ 토큰 보안 저장소 (Bearer 주입 + 구버전 평문 토큰 마이그레이션에 사용)
import 'package:heat_trip_flutter/features/auth/service/secure_token_store.dart';
// 전역 로그인 상태
import 'package:heat_trip_flutter/v2/data/auth_state.dart';
import 'package:heat_trip_flutter/v2/data/avatar_border_store.dart';
import 'package:heat_trip_flutter/v2/data/firebase_push.dart';
import 'package:heat_trip_flutter/v2/data/local_notification_sink.dart';
import 'package:heat_trip_flutter/v2/data/location_service.dart';
import 'package:heat_trip_flutter/v2/data/session_traces.dart';

Future<void> main() async {
  // 비동기 초기화 전에 바인딩
  WidgetsFlutterBinding.ensureInitialized();

  // 앱을 지웠다 다시 깔았으면 키체인에 남은 옛 로그인을 지운다 (#703). **무엇보다 먼저다** —
  // 새로 깔렸는지는 SharedPreferences 가 비었는가로 가르므로, 다른 코드가 먼저 쓰면 못 가른다.
  // 아래의 옛 토큰 옮기기와 `AuthState.init()` 보다도 앞이어야 한다.
  await AuthState.forgetLoginIfFreshInstall();

  // 환경값은 컴파일 타임 --dart-define 으로 들어온다 (Env). 런타임 로드가 없다. → 이슈 #29

  // 네이버 지도 SDK 초기화.
  //
  // Client ID 가 없으면 **여기서 건너뛰고**, 지도를 그리는 화면 셋이 `Env.hasNaverMap` 을
  // 보고 안내문으로 대신한다(explore · walk_tracking · emotion_map). 예전 주석은 "감정지도
  // 탭만 안내문 표시" 였는데 두 번 틀렸다 — 감정지도는 탭이 아니고, 안내문은 없었다.
  // 그래서 키 없는 빌드는 빨간 assertion 을 그대로 보여 줬다 (이슈 #182).
  final naverClientId = Env.naverMapClientId;
  if (naverClientId.isNotEmpty) {
    try {
      await FlutterNaverMap().init(
        clientId: naverClientId,
        onAuthFailed: (ex) => debugPrint('[NaverMap] auth failed: $ex'),
      );
    } catch (e) {
      debugPrint('[NaverMap] init failed: $e');
    }
  } else {
    debugPrint('[NaverMap] NAVER_MAP_CLIENT_ID 미설정 — 지도 비활성');
  }

  // 위치 이용중지(위치정보법 제24조) 설정을 되살린다. **첫 화면이 그려지기 전에**
  // 해야 한다 — 늦으면 중단해 둔 사용자의 현위치를 한 번 조회한 뒤에 꺼진다.
  await LocationService.restorePaused();

  // 고른 아바타 테두리 색을 되살린다(#516). 첫 프레임 전에 해야 기본색으로 한 번
  // 그려졌다가 바뀌는 깜빡임이 없다.
  await const AvatarBorderStore().restore();

  // 구버전(SharedPreferences 평문 'jwt_token') → 보안 저장소 1회 마이그레이션.
  // 로그인 상태를 복원하기 전에 돌려야 기존 사용자가 재로그인 없이 넘어온다.
  await SecureTokenStore.instance.migrateLegacyToken();

  // 세션이 끝나면(refresh 불가 · 재시도 후에도 401) 상태만 내린다 (#11).
  // 저장된 토큰을 지우는 것은 AuthedClient 가 이미 했다.
  //
  // **여기서 화면을 직접 옮기지 않는다.** 라우터가 `AuthState.status` 를
  // `refreshListenable` 로 듣고 있어서(#12), 보호 라우트에 있었다면 알아서 로그인
  // 화면으로 밀려나고 공개 라우트(지도·탐색)에 있었다면 그대로 둘러보기를 이어간다.
  // 예전처럼 무조건 `goNamed('login')` 을 하면, 지도를 보던 사용자가 백그라운드
  // 요청 하나 때문에 로그인 화면으로 튕긴다.
  // 세션이 끝날 때 예약된 알림을 지우는 구현을 꽂는다. `session_traces.dart` 가
  // `flutter_local_notifications` 를 직접 import 하면 순수 테스트가 채널 없이
  // 던지므로, 조립은 여기서 한다(#513).
  sessionNotifications = () => LocalNotificationSink();

  AuthedClient.instance.onSessionExpired = () async {
    await AuthState.markSessionExpired();
  };

  // 운영자가 이 계정을 정지했으면(403 ACCOUNT_SUSPENDED) 상태를 정지로 둔다 (#831). 위와 같은
  // 이유로 화면은 옮기지 않는다 — 라우터가 어느 경로든 정지 안내로 보낸다. 앱을 켤 때의
  // `AuthState.init()` 보다 **먼저** 이어야 한다. 그 첫 `GET /auth/me` 가 정지를 처음 알리는 요청이다.
  AuthedClient.instance.onAccountSuspended = (message) async {
    AuthState.markSuspended(message);
  };

  // 저장된 토큰을 서버(`GET /auth/me`)로 검증한다. **await 하지 않는다** —
  // 여기서 네트워크 왕복을 기다리면 첫 프레임 자체가 늦는다. 검증이 끝날 때까지
  // 상태는 `AuthStatus.unknown` 이고 라우터는 스플래시를 띄운다(완료 조건 7).
  unawaited(AuthState.init());

  // 서버 푸시(#83). 로그인이 확정되면 기기 토큰을 서버에 두고, 온 푸시를 기기 알림과 같은 길로
  // 보낸다. Firebase 설정 파일이 없는 빌드면 안에서 잡고 푸시만 끈다 — 역시 await 하지 않는다.
  unawaited(FirebasePush.start());

  // Flutter 위젯 트리에서 발생한 모든 에러를 콘솔로
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    // 필요 시 Sentry/Crashlytics 전송 지점
  };

  // 위젯 빌드 중 에러 UI 대체
  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (kReleaseMode) {
      return const SizedBox.shrink(); // 릴리스에선 빈 위젯
    }
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: .3)),
        ),
        child: SingleChildScrollView(
          child: Text(
            'Widget build error:\n\n${details.exceptionAsString()}',
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ),
    );
  };

  // 프레임워크 밖에서 던져진 예외도 잡아 앱 종료 방지
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('UNCAUGHT (PlatformDispatcher): $error');
    if (kDebugMode) {
      debugPrintStack(stackTrace: stack);
    }
    return true; // true 반환 시 프로세스 종료를 막음
  };

  // 존을 쓰지 않는다 — 비동기 예외는 바로 위의 `PlatformDispatcher.instance.onError`
  // 한 곳으로 모인다(프레임워크 권장).
  //
  // 예전에는 `runZonedGuarded(() => runApp(...))` 였는데, 바인딩은 :38 에서 **존 밖**
  // 에서 초기화되고 `runApp` 만 존 안에서 불렸다. 그래서 콜드 스타트마다 프레임워크가
  // `Zone mismatch` assertion 을 던졌고(에뮬레이터 logcat 실측), **잡기로 한 비동기
  // 예외가 실제로 그 존으로 안 갔다** — 잡는 장치를 달아 두고 안 잡히는 상태였다(#514).
  runApp(const HeatTrip());
}

class HeatTrip extends StatelessWidget {
  const HeatTrip({super.key});

  @override
  Widget build(BuildContext context) {
    // 베이스 URL은 Env 단일 진입점 사용(운영/로컬 전환 일원화).
    final baseUrl = Env.apiBase;

    return MultiProvider(
      providers: [
        // [A] MediaApiClient: 인증 헤더 부착과 401 갱신은 AuthedClient 가 한다 (#11).
        Provider(create: (_) => MediaApiClient(baseUrl: baseUrl)),
        // [B] MediaRepository: API 클라이언트를 의존성으로 받음. [③]
        ProxyProvider<MediaApiClient, MediaRepository>(
          update: (_, api, __) => MediaRepository(api),
        ),
      ],
      child: MaterialApp.router(
        title: 'Pawloop',
        debugShowCheckedModeBanner: false,
        theme: theme(),
        // 머티리얼이 만드는 문구(날짜·시각 고르기, 툴팁, 붙여넣기 메뉴)를 한국어로 — #443.
        // 앱의 글자는 전부 한국어라 기기 언어와 상관없이 ko 로 고정한다. 영어 기기에서 앱 글은
        // 한국어인데 달력만 영어인 것이 오히려 이상하다.
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        routerConfig: appRouter,
        builder: (context, child) => child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/* ─────────────────────────── 각주 ───────────────────────────
[①] /media 엔드포인트는 @SecurityRequirement에 의해 인증이 필요합니다.
     tokenProvider를 주입하지 않으면 업로드 시 401/403이 떨어지고,
     로컬 미리보기만 보이는 "착시"가 발생합니다.

[②] baseUrl은 dev/prod에서 달라질 수 있습니다. 빌드 시 --dart-define 으로 관리하세요.
     (.env 에셋 번들링은 폐기했습니다 → 이슈 #29)

[③] AvatarPicker → MediaRepository → MediaApiClient → 백엔드(/media)
     라는 계층으로 연결되어 있으며, Provider가 없으면 의존성 주입에 실패합니다.
────────────────────────────────────────────────────────── */
