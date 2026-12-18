import 'package:flutter/rendering.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

void main() {
  test('the reflection geometry', () {
    const height = 225.0;
    const band = 75.0;
    const slices = 6;
    final slice = band / slices;

    // The flip, as implemented.
    final flip = Matrix4.identity()
      ..translate(0.0, height)
      ..scaleByDouble(1.0, -1.0, 1.0, 1.0);

    // The per-slice shift, as `Transform.translate` builds it.
    final shift = Matrix4.translationValues(0, -1 * slice, 0);

    double y(Matrix4 m, double v) => m.transform3(Vector3(0, v, 0)).y;

    // ignore: avoid_print
    print('SLICE flip alone: artwork top=${y(flip, 0)} bottom=${y(flip, height)}');
    // ignore: avoid_print
    print('SLICE shifted:    artwork top=${y(shift * flip, 0)} '
        'bottom=${y(shift * flip, height)}');
    // ignore: avoid_print
    print('SLICE visible band after shift: '
        'artwork y in [${-y(shift * flip, 0)}, ${-y(shift * flip, 0) + band}]');
  });
}
