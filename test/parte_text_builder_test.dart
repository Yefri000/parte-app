import 'package:flutter_test/flutter_test.dart';
import 'package:parte/models/parte.dart';
import 'package:parte/models/situacion.dart';
import 'package:parte/services/parte_calculator.dart';
import 'package:parte/services/parte_text_builder.dart';
import 'package:parte/utils/year_label.dart';

DetalleParte _d(int id, String nombre, String grupo, int orden, Situacion s) =>
    DetalleParte(
      id: id,
      parteId: 1,
      estudianteId: id,
      nombreEstudiante: nombre,
      nombreGrupo: grupo,
      ordenGrupo: orden,
      situacion: s,
    );

void main() {
  test('etiquetas abreviadas de año', () {
    expect(shortYearLabel('Primer año'), '1er año');
    expect(shortYearLabel('Segundo año'), '2do año');
    expect(shortYearLabel('Tercer Año'), '3er año');
    expect(shortYearLabel('cuarto año'), '4to año');
    expect(shortYearLabel('Quinto'), '5to año');
    expect(shortYearLabel('6to año'), '6to año');
    expect(shortYearLabel('Séptimo año'), '7mo año');
    expect(shortYearLabel('Cadetes nuevos'), 'Cadetes nuevos');
  });

  test('genera el texto con el formato exacto', () {
    final detalles = [
      _d(1, 'Yefri Antony Cuenca Mamani', 'Primer año', 0, Situacion.falta),
      _d(2, 'Alex Rodriguez Godoy', 'Segundo año', 1, Situacion.falta),
      _d(3, 'Jose Amapo Armando Rivera', 'Primer año', 0, Situacion.permiso),
      _d(4, 'Ismael Rojas Agarapi', 'Cuarto año', 3, Situacion.permiso),
      _d(5, 'Carlos Mendoza Flores', 'Segundo año', 1, Situacion.guardia),
      _d(6, 'Otro Estudiante', 'Tercer año', 2, Situacion.falta),
      _d(7, 'Uno Que Forma', 'Tercer año', 2, Situacion.forma),
    ];
    final totales = ParteCalculator.fromSituaciones(
      detalles.map((d) => d.situacion),
    );
    final text = ParteTextBuilder.build(
      nombreOficial: 'Cap. Juan Pérez',
      totales: totales,
      detalles: detalles,
    );
    const expected = '''PARTE!!

CAP DE SERVICIO: Cap. Juan Pérez

Efectivo: 7

Faltan: 3

Permisos: 2

Guardias: 1

Forman: 1

Total: 7


FALTAS

-1er año-

Est. Yefri Antony Cuenca Mamani

-2do año-

Est. Alex Rodriguez Godoy

-3er año-

Est. Otro Estudiante


PERMISOS

-1er año-

Est. Jose Amapo Armando Rivera

-4to año-

Est. Ismael Rojas Agarapi


GUARDIAS

-2do año-

Est. Carlos Mendoza Flores''';
    expect(text, expected);
  });

  test('omite secciones y años vacíos, ordena por orden del grupo', () {
    final detalles = [
      _d(1, 'Zeta', 'Quinto año', 4, Situacion.falta),
      _d(2, 'Alfa', 'Primer año', 0, Situacion.falta),
      _d(3, 'Beta', 'Primer año', 0, Situacion.falta),
      _d(4, 'Forma', 'Segundo año', 1, Situacion.forma),
    ];
    final totales = ParteCalculator.fromSituaciones(
      detalles.map((d) => d.situacion),
    );
    final text = ParteTextBuilder.build(
      nombreOficial: 'Tte. X',
      totales: totales,
      detalles: detalles,
    );
    expect(text, isNot(contains('PERMISOS')));
    expect(text, isNot(contains('GUARDIAS')));
    expect(text, isNot(contains('2do año')));
    expect(text, isNot(contains('Forma\n')));
    expect(
      text,
      endsWith(
        'FALTAS\n\n-1er año-\n\nEst. Alfa\nEst. Beta\n\n-5to año-\n\nEst. Zeta',
      ),
    );
  });

  test('sin novedades termina en Total', () {
    final detalles = [_d(1, 'A', 'Primer año', 0, Situacion.forma)];
    final text = ParteTextBuilder.build(
      nombreOficial: 'Cap. Y',
      totales: ParteCalculator.fromSituaciones(
        detalles.map((d) => d.situacion),
      ),
      detalles: detalles,
    );
    expect(text, endsWith('Total: 1'));
  });
}
