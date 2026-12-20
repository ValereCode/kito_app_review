import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';

void main() {
  test('both engines are public and share the same interface', () {
    expect(const MethodChannelReviewEngine(), isA<ReviewEngine>());
    expect(FakeReviewEngine(), isA<ReviewEngine>());
  });
}
