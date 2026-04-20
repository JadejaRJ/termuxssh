class SshConnection {
  final int? id;
  final String name;
  final String host;
  final int port;
  final String username;

  const SshConnection({
    this.id,
    required this.name,
    required this.host,
    this.port = 22,
    required this.username,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'host': host,
        'port': port,
        'username': username,
      };

  factory SshConnection.fromMap(Map<String, dynamic> map) => SshConnection(
        id: map['id'] as int?,
        name: map['name'] as String,
        host: map['host'] as String,
        port: map['port'] as int,
        username: map['username'] as String,
      );

  SshConnection copyWith({
    int? id,
    String? name,
    String? host,
    int? port,
    String? username,
  }) =>
      SshConnection(
        id: id ?? this.id,
        name: name ?? this.name,
        host: host ?? this.host,
        port: port ?? this.port,
        username: username ?? this.username,
      );
}
