import 'package:flutter_app/stream/segment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tryInt reads ints and numeric strings', () {
    expect(tryInt(12), 12);
    expect(tryInt(12.8), 12);
    expect(tryInt('42'), 42);
    expect(tryInt(''), null);
    expect(tryInt(null), null);
  });

  test('selectStream skips a broken range and keeps a usable itag', () {
    final streams = {
      '136': {
        'itag': 136,
        'type': 'video/mp4; codecs="avc1"',
        'len': '10',
        'initRange': {'start': 0, 'end': 1},
        'indexRange': {'start': 'x', 'end': 2},
      },
      '134': {
        'itag': '134',
        'type': 'video/mp4; codecs="avc1"',
        'len': 100,
        'initRange': {'start': 0, 'end': 10},
        'indexRange': {'start': 11, 'end': 20},
      },
    };

    final picked = selectStream(streams, ['136', '134']);

    expect(picked?['itag'], '134');
    expect(validByteRange(asStringKeyMap(picked?['indexRange'])), isTrue);
  });
}
