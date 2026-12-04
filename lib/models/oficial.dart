class Oficial {
  const Oficial({required this.id, required this.nombre, required this.activo});

  final int id;
  final String nombre;
  final bool activo;

  factory Oficial.fromMap(Map<String, Object?> m) => Oficial(
    id: m['id'] as int,
    nombre: m['nombre'] as String,
    activo: (m['activo'] as int) == 1,
  );
}
