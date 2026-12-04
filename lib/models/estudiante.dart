class Estudiante {
  const Estudiante({
    required this.id,
    required this.nombre,
    required this.grupoId,
    required this.activo,
  });

  final int id;
  final String nombre;
  final int grupoId;
  final bool activo;

  factory Estudiante.fromMap(Map<String, Object?> m) => Estudiante(
    id: m['id'] as int,
    nombre: m['nombre'] as String,
    grupoId: m['grupo_id'] as int,
    activo: (m['activo'] as int) == 1,
  );
}
