// File: lib/models/employee_model.dart
class Employee {
  final String uid;
  final String name;
  final String email;
  final String role; // 'kasir' atau 'pemilik'

  Employee({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  bool get isPemilik => role == 'pemilik';
  bool get isKasir => role == 'kasir';

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return Employee(
      uid: documentId ?? map['uid'] ?? '',
      name: map['name'] ?? 'Pengguna',
      email: map['email'] ?? '',
      role: map['role'] ?? 'kasir',
    );
  }
}