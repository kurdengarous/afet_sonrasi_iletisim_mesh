import 'package:afetnet/features/mesh/domain/services/deduplication_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeduplicationFilter', () {
    test('ilk görüşte false, ikinci görüşte true', () {
      final f = DeduplicationFilter();
      expect(f.containsAndAdd('p1'), isFalse);
      expect(f.containsAndAdd('p1'), isTrue);
    });

    test('maxSize aşılınca FIFO eviction', () {
      final f = DeduplicationFilter(maxSize: 3);
      f.containsAndAdd('a');
      f.containsAndAdd('b');
      f.containsAndAdd('c');
      f.containsAndAdd('d'); // a evict
      expect(f.contains('a'), isFalse);
      expect(f.contains('d'), isTrue);
      expect(f.size, 3);
    });

    test('purgeOlderThan eski kayıtları temizler', () async {
      final f = DeduplicationFilter();
      f.containsAndAdd('old');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      f.containsAndAdd('new');
      f.purgeOlderThan(const Duration(milliseconds: 25));
      expect(f.contains('old'), isFalse);
      expect(f.contains('new'), isTrue);
    });
  });
}
