import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/models/media.dart';
import 'package:vd_gem/core/models/simple_tour.dart';

void main() {
  const original = 'http://x/storage/media/images/a.jpg';
  const thumb = 'http://x/storage/media/images/variants/1_w400.webp';
  const medium = 'http://x/storage/media/images/variants/1_w1200.webp';

  test('listes : miniature, fiches : version moyenne', () {
    final media = Media.fromJson({
      'id': 1,
      'url': original,
      'thumbnail_url': thumb,
      'medium_url': medium,
    });
    expect(media.imageUrl, thumb);
    expect(media.detailUrl, medium);
    expect(media.url, original, reason: 'l\'original reste disponible');
  });

  test('sans variante (ancien backend ou image pas encore traitée) : original',
      () {
    for (final json in [
      {'id': 1, 'url': original},
      {'id': 1, 'url': original, 'thumbnail_url': '', 'medium_url': ''},
    ]) {
      final media = Media.fromJson(json);
      expect(media.imageUrl, original);
      expect(media.detailUrl, original);
    }
  });

  test('carte de circuit simplifiée : miniature', () {
    final tour = SimpleTour.fromJson({
      'id': 5,
      'slug': 'plongee',
      'title': 'Plongée',
      'difficulty_level': 'easy',
      'price': '0',
      'is_featured': false,
      'featured_image': {'url': original, 'thumbnail_url': thumb},
    });
    expect(tour.firstImageUrl, thumb);
  });
}
