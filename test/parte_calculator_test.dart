import 'package:flutter_test/flutter_test.dart';
import 'package:parte/models/parte_totales.dart';
import 'package:parte/models/situacion.dart';
import 'package:parte/services/parte_calculator.dart';

void main() {
  group('ParteCalculator.fromCounts', () {
    test('ejemplo de 150 efectivos', () {
      final t = ParteCalculator.fromCounts(
        efectivo: 150,
        faltan: 7,
        permisos: 8,
        guardias: 5,
      );
      expect(t.forman, 130);
      expect(t.total, 150);
      expect(ParteCalculator.isConsistent(t), isTrue);
    });

    test('sin novedades: todos forman', () {
      final t = ParteCalculator.fromCounts(
        efectivo: 40,
        faltan: 0,
        permisos: 0,
        guardias: 0,
      );
      expect(t.forman, 40);
    });

    test('padrón vacío produce ceros', () {
      final t = ParteCalculator.fromCounts(
        efectivo: 0,
        faltan: 0,
        permisos: 0,
        guardias: 0,
      );
      expect(t, ParteTotales.zero);
    });

    test('rechaza conteos negativos', () {
      expect(
        () => ParteCalculator.fromCounts(
          efectivo: 10,
          faltan: 0,
          permisos: 0,
          guardias: -1,
        ),
        throwsArgumentError,
      );
    });

    test('rechaza novedades que superan el efectivo', () {
      expect(
        () => ParteCalculator.fromCounts(
          efectivo: 5,
          faltan: 1,
          permisos: 2,
          guardias: 3,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ParteCalculator.fromSituaciones', () {
    test('cuenta cada situación una sola vez', () {
      final t = ParteCalculator.fromSituaciones([
        Situacion.forma,
        Situacion.forma,
        Situacion.falta,
        Situacion.permiso,
        Situacion.permiso,
        Situacion.guardia,
      ]);
      expect(t.efectivo, 6);
      expect(t.faltan, 1);
      expect(t.permisos, 2);
      expect(t.guardias, 1);
      expect(t.forman, 2);
      expect(t.efectivo, t.faltan + t.permisos + t.guardias + t.forman);
    });

    test('las igualdades se cumplen para todas las combinaciones', () {
      for (var f = 0; f <= 4; f++) {
        for (var p = 0; p <= 4; p++) {
          for (var g = 0; g <= 4; g++) {
            final s = [
              ...List.filled(f, Situacion.falta),
              ...List.filled(p, Situacion.permiso),
              ...List.filled(g, Situacion.guardia),
              ...List.filled(5, Situacion.forma),
            ];
            final t = ParteCalculator.fromSituaciones(s);
            expect(ParteCalculator.isConsistent(t), isTrue);
            expect(t.forman, 5);
          }
        }
      }
    });
  });

  test('solo existen falta, permiso y guardia; guardia al final', () {
    expect(Situacion.marcables, [
      Situacion.falta,
      Situacion.permiso,
      Situacion.guardia,
    ]);
    // Los datos antiguos con "No forma" se leen como falta.
    expect(Situacion.fromDb('NO_FORMA'), Situacion.falta);
  });

  test('isConsistent detecta totales incoherentes', () {
    const t = ParteTotales(
      efectivo: 10,
      faltan: 1,
      permisos: 1,
      guardias: 1,
      forman: 6,
      total: 10,
    );
    expect(ParteCalculator.isConsistent(t), isFalse);
  });
}
