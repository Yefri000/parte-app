import 'parte_totales.dart';
import 'situacion.dart';

enum EstadoParte {
  borrador('BORRADOR', 'En curso'),
  generado('GENERADO', 'Generado');

  const EstadoParte(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static EstadoParte fromDb(String v) =>
      EstadoParte.values.firstWhere((e) => e.dbValue == v);
}

class Parte {
  const Parte({
    required this.id,
    required this.fechaCreacion,
    required this.fechaModificacion,
    required this.estado,
    required this.oficialId,
    required this.nombreOficial,
    required this.nombreControlador,
    required this.totales,
  });

  final int id;
  final DateTime fechaCreacion;
  final DateTime fechaModificacion;
  final EstadoParte estado;
  final int? oficialId;
  final String nombreOficial;
  final String nombreControlador;
  final ParteTotales totales;

  bool get esBorrador => estado == EstadoParte.borrador;

  /// Verdadero si hubo cambios después de crear el parte.
  bool get fueEditado =>
      fechaModificacion.difference(fechaCreacion).inMinutes >= 1;

  factory Parte.fromMap(Map<String, Object?> m) => Parte(
    id: m['id'] as int,
    fechaCreacion: DateTime.fromMillisecondsSinceEpoch(
      m['fecha_creacion'] as int,
    ),
    fechaModificacion: DateTime.fromMillisecondsSinceEpoch(
      m['fecha_modificacion'] as int,
    ),
    estado: EstadoParte.fromDb(m['estado'] as String),
    oficialId: m['oficial_id'] as int?,
    nombreOficial: m['nombre_oficial_snapshot'] as String,
    nombreControlador: m['nombre_controlador_snapshot'] as String,
    totales: ParteTotales.fromMap(m),
  );
}

/// Copia histórica de un estudiante dentro de un parte.
class DetalleParte {
  const DetalleParte({
    required this.id,
    required this.parteId,
    required this.estudianteId,
    required this.nombreEstudiante,
    required this.nombreGrupo,
    required this.ordenGrupo,
    required this.situacion,
  });

  final int id;
  final int parteId;
  final int? estudianteId;
  final String nombreEstudiante;
  final String nombreGrupo;
  final int ordenGrupo;
  final Situacion situacion;

  DetalleParte copyWith({Situacion? situacion}) => DetalleParte(
    id: id,
    parteId: parteId,
    estudianteId: estudianteId,
    nombreEstudiante: nombreEstudiante,
    nombreGrupo: nombreGrupo,
    ordenGrupo: ordenGrupo,
    situacion: situacion ?? this.situacion,
  );

  factory DetalleParte.fromMap(Map<String, Object?> m) => DetalleParte(
    id: m['id'] as int,
    parteId: m['parte_id'] as int,
    estudianteId: m['estudiante_id'] as int?,
    nombreEstudiante: m['nombre_estudiante_snapshot'] as String,
    nombreGrupo: m['nombre_grupo_snapshot'] as String,
    ordenGrupo: m['orden_grupo_snapshot'] as int,
    situacion: Situacion.fromDb(m['situacion'] as String),
  );
}
