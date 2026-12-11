// 지도를 다시 그리기 전에 옛 핀을 치우는 법 (#760) — 아이폰에서 한꺼번에 지우면 그 뒤로
// 클러스터 핀이 안 그려져, 붙어 있는 장소가 통째로 지도에서 빠졌다.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heat_trip_flutter/v2/domain/map_pins.dart';

void main() {
  // 지우기를 부른 기록 — 'one:<id>' 는 하나씩, 'all' 은 한꺼번에.
  late List<String> calls;
  Future<void> deleteOne(String id) async => calls.add('one:$id');
  Future<void> clearAll() async => calls.add('all');

  setUp(() => calls = []);

  group('플랫폼으로 고른다', () {
    test('아이폰은 id 로 하나씩 — 한꺼번에 지우면 그 뒤로 클러스터 핀이 안 그려진다', () {
      expect(MapPins.forPlatform(TargetPlatform.iOS).sweep, PinSweep.byId);
    });

    test('안드로이드는 한꺼번에 — 기기로 재 보기 전에는 잘 되는 길을 안 바꾼다', () {
      expect(MapPins.forPlatform(TargetPlatform.android).sweep, PinSweep.clearAll);
    });
  });

  group('아이폰 — 올린 핀만 id 로 하나씩', () {
    test('올린 핀을 하나씩 지우고, 한꺼번에 지우기는 부르지 않는다', () async {
      final pins = MapPins(PinSweep.byId);
      final map = Object();
      pins.shown(map, ['a', 'b', 'c']);

      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['one:a', 'one:b', 'one:c'],
          reason: '한꺼번에 지우기(all)가 한 번이라도 불리면 그 뒤로 클러스터 핀이 안 그려진다');
    });

    test('처음 그릴 때는 지울 것이 없다 — 아무것도 부르지 않는다', () async {
      final pins = MapPins(PinSweep.byId);

      await pins.sweepOn(Object(), deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, isEmpty,
          reason: '첫 그리기에도 치우기가 먼저 불린다 — 예전에는 여기서 한꺼번에 지워 처음부터 빈 지도였다');
    });

    test('지도가 새로 만들어졌으면 옛 지도의 핀을 지우러 가지 않는다', () async {
      final pins = MapPins(PinSweep.byId);
      pins.shown(Object(), ['a', 'b']);

      // 목록 ↔ 지도를 오가면 새 지도(새 컨트롤러)가 온다.
      await pins.sweepOn(Object(), deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, isEmpty);
    });

    test('한 번 치우면 잊는다 — 같은 핀을 두 번 지우지 않는다', () async {
      final pins = MapPins(PinSweep.byId);
      final map = Object();
      pins.shown(map, ['a']);

      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);
      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['one:a']);
    });

    test('새 지도에서 치운 뒤에는 옛 지도로 돌아가도 그 핀을 찾지 않는다', () async {
      final pins = MapPins(PinSweep.byId);
      final oldMap = Object();
      pins.shown(oldMap, ['a']);

      await pins.sweepOn(Object(), deleteOne: deleteOne, clearAll: clearAll);
      await pins.sweepOn(oldMap, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, isEmpty, reason: '치우면 기억이 빈다 — 어느 지도에서 치웠든');
    });

    test('다시 올리면 마지막에 올린 것만 기억한다', () async {
      final pins = MapPins(PinSweep.byId);
      final map = Object();
      pins.shown(map, ['a', 'b']);
      pins.shown(map, ['c']);

      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['one:c']);
    });

    test('넘긴 목록을 나중에 바꿔도 기억은 그대로다', () async {
      final pins = MapPins(PinSweep.byId);
      final map = Object();
      final ids = ['a', 'b'];
      pins.shown(map, ids);
      ids.add('z');

      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['one:a', 'one:b']);
    });
  });

  group('안드로이드 — 지금까지처럼 한꺼번에', () {
    test('한꺼번에 한 번 지우고, id 로는 지우지 않는다', () async {
      final pins = MapPins(PinSweep.clearAll);
      final map = Object();
      pins.shown(map, ['a', 'b']);

      await pins.sweepOn(map, deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['all']);
    });

    test('처음 그릴 때도 한꺼번에 지운다 — 고치기 전과 같다', () async {
      final pins = MapPins(PinSweep.clearAll);

      await pins.sweepOn(Object(), deleteOne: deleteOne, clearAll: clearAll);

      expect(calls, ['all']);
    });
  });
}
