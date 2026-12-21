import 'package:flutter/rendering.dart' show Matrix4, MatrixUtils;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reflection samples the bottom of the artwork in reverse', () {
    const height = 225.0;
    const slice = 75.0 / 6;
    final flip = Matrix4.identity()
      ..translateByDouble(0, height, 0, 1)
      ..scaleByDouble(1, -1, 1, 1);
    final shift = Matrix4.translationValues(0, -slice, 0);

    double y(Matrix4 matrix, double input) =>
        MatrixUtils.transformPoint(matrix, Offset(0, input)).dy;

    expect(y(flip, height), 0);
    expect(y(flip, 0), height);
    expect(y(shift * flip, height - slice), 0);
    expect(y(shift * flip, height), -slice);
  });
}
