import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/owner_home/presentation/screens/vet_search_tab.dart';

void main() {
  const row = {'verification_status': 'approved', 'clinic_city': 'Lahore',
    'clinic_address': 'Johar Town', 'clinic_name': 'Pet Care'};
  test('Search matches mixed case and multiple location terms', () {
    expect(matchesClinic(row, '  JOHAR   lahore '), isTrue);
    expect(matchesClinic(row, 'Pet Care'), isTrue);
    expect(matchesClinic(row, 'Karachi'), isFalse);
  });
  test('Blank searches still exclude unapproved clinics', () {
    expect(matchesClinic(row, ''), isTrue);
    for (final status in ['pending', 'rejected']) {
      expect(matchesClinic({...row, 'verification_status': status}, ''), isFalse);
    }
  });
}
