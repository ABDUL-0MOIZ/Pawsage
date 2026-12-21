import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/core/errors/app_exception.dart';
import 'package:pawsage/features/health_records/data/health_record_repository.dart';
import 'package:pawsage/features/owner_home/data/pet_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient('https://example.invalid', 'test-only');
  });
  tearDown(() async { await client.dispose(); });

  test('S1-25: reject a different owner’s photo before download', () {
    final store = SupabasePetStore(client, 'owner-a');
    expect(() => store.photoBytes('owner-b/photo.jpg'), throwsFormatException);
  });

  test('S1-25: signed-out user cannot request the care timeline', () async {
    await expectLater(
      HealthRecordRepository(client).getTimeline('pet-a'),
      throwsA(isA<AppException>().having((e) => e.title, 'title', 'Signed out')),
    );
  });
}
