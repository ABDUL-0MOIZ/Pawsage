class RouteNames {
  RouteNames._();

  static const splash = '/';
  static const welcome = '/welcome';
  static const signedOut = '/signed-out';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const setNewPassword = '/set-new-password';
  static const passwordUpdated = '/password-updated';

  static const ownerHome = '/owner';
  static const recordVaccination = '/owner/vaccination/record';
  static const vaccinationSchedule = '/owner/vaccination/schedule';

  static const petTimelinePattern = '/owner/pets/:petId/health';
  static const addRecordPattern = '/owner/pets/:petId/health/add';
  static const recordDetailPattern =
      '/owner/pets/:petId/health/records/:recordId';

  static String petTimeline(String petId) => '/owner/pets/$petId/health';
  static String addRecord(String petId) => '/owner/pets/$petId/health/add';
  static String recordDetail(String petId, String recordId) =>
      '/owner/pets/$petId/health/records/$recordId';

  static const vetHome = '/vet';
  static const vetRegistration = '/vet/register';
  static const vetVerification = '/vet/verification';
  static const adminHome = '/admin';

  static const publicRoutes = {
    welcome,
    signedOut,
    signIn,
    signUp,
    forgotPassword,
    passwordUpdated,
  };
}
