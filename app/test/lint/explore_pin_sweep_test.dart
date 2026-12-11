// 탐색 지도의 옛 핀은 반드시 `MapPins` 를 거쳐 치운다 — 이슈 #760.
//
// ## 왜 소스를 훑나
//
// `MapPins` 자체는 `map_pins_test` 가 잰다 — "아이폰은 id 로 하나씩, 안드로이드는 한꺼번에".
// 그런데 지도 화면이 그 자리를 **안 거치고** `clearOverlays(type: clusterableMarker)` 를 직접
// 부르면 그 테스트는 초록인데 아이폰 지도는 다시 빈다. 고친 것이 규칙이 아니라 **부르는 자리**
// 이기 때문이다.
//
// 지도 화면은 위젯 테스트에서 안 뜨고(네이버 지도는 플랫폼 뷰다), 이 문제는 아이폰에서만 난다.
// 그래서 소스로 잠근다 — `explore_marker_icon_cache_test` 와 같은 이유다.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../v2/support/dart_source.dart';

/// 검사하는 파일. 이 경로가 바뀌면 테스트가 먼저 말한다.
const _screen = 'lib/v2/screens/explore_screen.dart';

/// 장소 핀을 한꺼번에 지우는 호출 — 아이폰에서는 이것이 클러스터 핀을 끊는다.
const _clearPins = 'clearOverlays(type: NOverlayType.clusterableMarker)';

void main() {
  late String source;

  setUpAll(() {
    final file = File(_screen);
    if (!file.existsSync()) {
      fail('$_screen 가 없습니다. 테스트를 app/ 에서 돌리고 있는지 확인하세요.');
    }
    source = stripCommentsKeepingLines(file.readAsStringSync());
  });

  test('치우는 법을 플랫폼으로 고른다', () {
    expect(source, contains('MapPins.forPlatform(defaultTargetPlatform)'),
        reason: '이 줄이 없으면 아이폰도 한꺼번에 지울 수 있다(#760)');
  });

  test('핀을 한꺼번에 지우는 자리는 MapPins 에 넘기는 하나뿐이다', () {
    expect(occurrencesOf(_clearPins, source), 1,
        reason: '두 번째 자리는 MapPins 를 안 거치고 지운 것입니다. 아이폰에서 그 뒤로 클러스터 핀이 '
            '안 그려집니다 — 옛 핀은 _pins.sweepOn(...) 으로 치우세요.');
    expect(source, contains('clearAll: () => c.$_clearPins'),
        reason: '남은 한 자리는 MapPins 에 "안드로이드에서 쓸 길" 로 넘기는 것이어야 합니다');
  });

  test('아이폰 길은 핀을 id 로 지운다', () {
    expect(
        source,
        contains(
            'c.deleteOverlay(NOverlayInfo(type: NOverlayType.clusterableMarker, id: id))'),
        reason: 'MapPins 의 deleteOne 이 실제로 그 핀 하나를 지워야 합니다');
  });

  test('종류 없이 한꺼번에 지우지 않는다 — 클러스터 핀도, 사용자가 누른 코스 선도 같이 사라진다', () {
    expect(occurrencesOf('clearOverlays()', source), 0);
  });

  test('다시 그리기는 치운 뒤 적고, 적은 뒤 올린다', () {
    final body = methodBody(source, 'Future<void> _refreshMarkersNow() async {');
    final sweep = body.indexOf('_pins.sweepOn(');
    final shown = body.indexOf('_pins.shown(');
    final add = body.indexOf('addOverlayAll(');
    expect(sweep, isNot(-1), reason: '다시 그리기가 옛 핀을 안 치운다');
    expect(shown, isNot(-1), reason: '올린 핀을 안 적으면 다음 번에 아이폰에서 못 지운다');
    expect(add, isNot(-1));
    expect(sweep < add, isTrue, reason: '새 핀을 올린 뒤에 치우면 새 핀까지 지운다');
    expect(shown < add, isTrue,
        reason: '올리기 전에 적어야, 올리다 중간에 실패해도 다음 번에 그 id 를 지우러 간다');
  });

  group('세는 장치가 실제로 가르는가', () {
    test('주석과 문자열 속 호출은 안 센다', () {
      const planted = '''
// await c.clearOverlays(type: NOverlayType.clusterableMarker);
/* c.clearOverlays() */
final hint = 'clearOverlays() 를 쓰지 마세요';
''';
      final stripped = stripCommentsKeepingLines(planted);
      expect(occurrencesOf(_clearPins, stripped), 0);
      expect(occurrencesOf('clearOverlays()', stripped), 0);
    });

    test('옛 코드를 심으면 개수가 올라간다', () {
      final planted = '$source\nFuture<void> old(c) async { await c.$_clearPins; }';
      expect(occurrencesOf(_clearPins, planted), 2,
          reason: '이 단언이 안 움직이면 위의 `1` 은 아무것도 안 재고 있는 것이다');
    });

    test('메서드 본문은 그 메서드에서 끝난다', () {
      const planted = '''
class A {
  Future<void> first() async {
    one();
  }

  Future<void> second() async {
    two();
  }
}
''';
      final body = methodBody(planted, 'Future<void> first() async {');
      expect(body, contains('one()'));
      expect(body, isNot(contains('two()')));
    });
  });
}

/// [needle] 이 [source] 에 몇 번 나오는가.
int occurrencesOf(String needle, String source) => needle.allMatches(source).length;

/// [signature] 로 시작하는 메서드의 본문 — 두 칸 들여쓴 닫는 괄호까지.
String methodBody(String source, String signature) {
  final start = source.indexOf(signature);
  if (start == -1) fail('$_screen 에 `$signature` 가 없습니다. 이름이 바뀌었다면 이 테스트도 고치세요.');
  final end = source.indexOf('\n  }\n', start);
  if (end == -1) fail('`$signature` 의 끝을 못 찾았습니다.');
  return source.substring(start, end);
}
