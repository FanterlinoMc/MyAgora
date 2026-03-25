import 'package:myagoraz/Models/review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Review toMap/fromMap round trip', () {
    final r = Review(
      id: 'r1',
      storeId: 's1',
      userId: 'u1',
      rating: 4,
      title: 'Good',
      text: 'Nice product',
      isVerified: true,
      replyCount: 2,
      helpfulCount: 3,
    );

    final m = r.toMap();
    final r2 = Review.fromMap(m);

    expect(r2.id, r.id);
    expect(r2.storeId, r.storeId);
    expect(r2.userId, r.userId);
    expect(r2.rating, r.rating);
    expect(r2.text, r.text);
    expect(r2.helpfulCount, r.helpfulCount);
  });
}
