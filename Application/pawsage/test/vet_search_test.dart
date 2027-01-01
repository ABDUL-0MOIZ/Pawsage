import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/owner_home/presentation/screens/vet_search_tab.dart';

void main() {
  const row = {
    'verification_status': 'approved',
    'clinic_city': 'Lahore',
    'clinic_address': 'Johar Town',
    'clinic_name': 'Pet Care',
  };
  test('Search matches mixed case and multiple location terms', () {
    expect(matchesClinic(row, '  JOHAR   lahore '), isTrue);
    expect(matchesClinic(row, 'Pet Care'), isTrue);
    expect(matchesClinic(row, 'Karachi'), isFalse);
  });
  test('Blank searches still exclude unapproved clinics', () {
    expect(matchesClinic(row, ''), isTrue);
    for (final status in ['pending', 'rejected']) {
      expect(
        matchesClinic({...row, 'verification_status': status}, ''),
        isFalse,
      );
    }
  });
  test('Filter combines vet name, specialty and verification', () {
    final vet = {...row, 'display_name': 'Dr Ali', 'specialization': 'Surgery'};
    expect(filterClinics([row, vet], 'ali lahore', 'Surgery', null), [vet]);
    expect(filterClinics([vet], '', 'Dental', null), isEmpty);
  });
  test('Nearest first excludes missing locations and ranks by distance', () {
    final near = {...row, 'latitude': 31.0, 'longitude': 74.0};
    final far = {...row, 'latitude': 32.0, 'longitude': 74.0};
    final found = filterClinics(
      [far, row, near],
      '',
      null,
      (lat: 31.0, lon: 74.0),
    );
    expect(found, hasLength(2));
    expect(found.first['km'], 0);
    expect(found.last['km'], closeTo(111.2, 1));
    expect(near.containsKey('km'), false);
    expect(filterClinics([far, row, near], '', null, null), hasLength(3));
  });
}
