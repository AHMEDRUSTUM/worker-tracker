class Worker {
  final String id;        // = uid
  final String firstName;
  final String lastName;
  final String jobTitle;
  final String siteId;    // المقرّ/الموقع المكلّف

  const Worker({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.jobTitle,
    required this.siteId,
  });
}
