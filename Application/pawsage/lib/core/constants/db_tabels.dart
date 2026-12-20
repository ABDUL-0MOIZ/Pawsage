/// Table, bucket aur column names ek jagah.
/// Backend mein naam badle to sirf yahan badlo.
class DbTables {
  DbTables._();

  static const profiles = 'profiles';
  static const vetProfiles = 'vet_profiles';
  static const vetDocuments = 'vet_documents';
  static const pets = 'pets';
  static const vaccinationRecords = 'vaccination_records';
}

class StorageBuckets {
  StorageBuckets._();

  static const vetDocuments = 'vet-documents';
  static const vaccinationCards = 'vaccination-cards';
}
