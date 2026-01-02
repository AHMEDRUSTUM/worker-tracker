enum UserRole { admin, worker }
enum UserStatus { pending, approved, rejected }

class UserDoc {
  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final String jobTitle;
  final UserRole role;
  final UserStatus status;
  final String? workerId;
  final DateTime? createdAt;

  const UserDoc({
    required this.uid,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.jobTitle,
    required this.role,
    required this.status,
    this.workerId,
    this.createdAt,
  });
}
