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
  static const vetHome = '/vet';
  static const vetRegistration = '/vet/register';
  static const vetVerification = '/vet/verification';
  static const adminHome = '/admin';

  // Owner: pets and health history
  static const addPet = '/owner/pets/add';
  static const petTimelinePattern = '/owner/pets/:petId';
  static const addRecordPattern = '/owner/pets/:petId/records/add';
  static const recordDetailPattern = '/owner/pets/:petId/records/:recordId';
  static String petTimeline(String petId) => '/owner/pets/$petId';
  static String addRecord(String petId) => '/owner/pets/$petId/records/add';
  static String recordDetail(String petId, String recordId) =>
      '/owner/pets/$petId/records/$recordId';

  static const publicRoutes = {signIn, signUp, forgotPassword};
}
