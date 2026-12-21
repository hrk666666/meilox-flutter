@Tags(['network'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/bundled_netease_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test(
    'podcast discovery opens a real feed and its first detail page',
    () async {
      final home = await BundledNeteaseSource.feature(
        'podcasts',
        'podcastHome',
        {},
      );
      expect(home, isA<Map>());
      final payload = home as Map;
      expect(payload['categories'], isNotEmpty);
      final featured = payload['featured'] as List;
      expect(featured, isNotEmpty);
      final id = (featured.first as Map)['id'];
      final detail = await BundledNeteaseSource.feature(
        'podcasts',
        'podcastDetail',
        {'id': id, 'limit': 3},
      ) as Map;
      expect((detail['podcast'] as Map)['id'], id);
      expect(detail['programs'], isNotEmpty);
      expect((detail['programs'] as List).length, lessThanOrEqualTo(3));
    },
    timeout: const Timeout(Duration(seconds: 70)),
  );
}
