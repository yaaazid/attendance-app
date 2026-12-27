class Profile {
  const Profile({required this.id, required this.name, this.email = '', this.role = 'basic', this.faces = const {}});

  final String id, name, email, role;

  /// Ciri wajah per mesin pembaca. Angkanya tidak bisa saling dibandingkan antar mesin.
  final Map<String, List<double>> faces;

  bool get isAdmin => role == 'admin';

  Profile copyWith({String? name, String? role, Map<String, List<double>>? faces}) =>
      Profile(id: id, name: name ?? this.name, email: email, role: role ?? this.role, faces: faces ?? this.faces);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'role': role, 'faces': faces};

  factory Profile.fromJson(Map<String, dynamic> m) => Profile(
    id: m['id'] as String,
    name: m['name'] as String,
    email: m['email'] as String? ?? '',
    role: m['role'] as String? ?? 'basic',
    faces: (m['faces'] as Map? ?? {}).map((k, v) => MapEntry('$k', numbers(v))),
  );
}

List<double> numbers(Object? v) => [for (final n in (v as List? ?? const [])) (n as num).toDouble()];
