class RouteNames {
  RouteNames._();

  static const splash = '/';

  // Public (login se pehle)
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const setNewPassword = '/set-new-password';

  // Role areas
  static const ownerHome = '/owner';
  static const recordVaccination = '/owner/vaccination/record';
  static const vaccinationSchedule = '/owner/vaccination/schedule';
  static const vetHome = '/vet';
  static const vetRegistration = '/vet/register';
  static const vetVerification = '/vet/verification';
  static const adminHome = '/admin';

  static const publicRoutes = {signIn, signUp, forgotPassword};
}
