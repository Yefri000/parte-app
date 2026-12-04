class Grupo {
  const Grupo({
    required this.id,
    required this.nombre,
    required this.orden,
    this.totalEstudiantes = 0,
    this.estudiantesActivos = 0,
  });

  final int id;
  final String nombre;
  final int orden;
  final int totalEstudiantes;
  final int estudiantesActivos;

  bool get vacio => totalEstudiantes == 0;

  factory Grupo.fromMap(Map<String, Object?> m) => Grupo(
    id: m['id'] as int,
    nombre: m['nombre'] as String,
    orden: m['orden'] as int,
    totalEstudiantes: (m['total'] as int?) ?? 0,
    estudiantesActivos: (m['activos'] as int?) ?? 0,
  );
}
