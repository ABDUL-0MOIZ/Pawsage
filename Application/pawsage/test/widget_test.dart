import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/core/router/app_router.dart';
import 'package:pawsage/core/router/route_names.dart';
import 'package:pawsage/features/auth/domain/entities/app_user.dart';
import 'package:pawsage/features/auth/domain/entities/user_role.dart';

void main() {
  group('homeFor', () {
    test('routes owners to owner home', () {
      const user = AppUser(
        id: 'owner-id',
        email: 'owner@example.com',
        fullName: 'Test Owner',
        role: UserRole.owner,
      );

      expect(homeFor(user), RouteNames.ownerHome);
    });

    test('routes admins to admin home', () {
      const user = AppUser(
        id: 'admin-id',
        email: 'admin@example.com',
        fullName: 'Test Admin',
        role: UserRole.admin,
      );

      expect(homeFor(user), RouteNames.adminHome);
    });

    test('routes vets without an application to registration', () {
      const user = AppUser(
        id: 'vet-id',
        email: 'vet@example.com',
        fullName: 'Test Vet',
        role: UserRole.vet,
      );

      expect(homeFor(user), RouteNames.vetRegistration);
    });
  });
}
