import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Abre y define el esquema SQLite de PARTE!!.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const fileName = 'parte.db';

  /// v2: se elimina la situación "No forma" (pasa a ser falta).
  static const version = 2;

  /// Abre la base de datos. [factory] y [path] permiten usar una base en
  /// memoria durante las pruebas.
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, _) => _createSchema(db),
        onUpgrade: _upgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _upgrade(Database db, int from, int to) async {
    if (from < 2) {
      // "No forma" y "Falta" significan lo mismo: se unifican en FALTA.
      await db.execute(
        "UPDATE detalle_parte SET situacion = 'FALTA' WHERE situacion = 'NO_FORMA'",
      );
      await db.execute('''
        UPDATE partes SET
          faltan = faltan + no_forman,
          no_forman = 0,
          asisten = efectivo - guardias - permisos - (faltan + no_forman),
          forman = efectivo - guardias - permisos - (faltan + no_forman)''');
    }
  }

  Future<void> close() => db.close();

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE configuracion (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nombre_controlador TEXT NOT NULL DEFAULT ''
      )''');
    batch.insert('configuracion', {'id': 1, 'nombre_controlador': ''});

    batch.execute('''
      CREATE TABLE grupos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL CHECK (length(trim(nombre)) > 0),
        nombre_norm TEXT NOT NULL UNIQUE,
        orden INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('CREATE INDEX idx_grupos_orden ON grupos(orden)');

    batch.execute('''
      CREATE TABLE estudiantes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL CHECK (length(trim(nombre)) > 0),
        nombre_norm TEXT NOT NULL UNIQUE,
        grupo_id INTEGER NOT NULL REFERENCES grupos(id) ON DELETE RESTRICT,
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1))
      )''');
    batch.execute(
      'CREATE INDEX idx_estudiantes_grupo ON estudiantes(grupo_id)',
    );

    batch.execute('''
      CREATE TABLE oficiales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL CHECK (length(trim(nombre)) > 0),
        nombre_norm TEXT NOT NULL UNIQUE,
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1))
      )''');

    batch.execute('''
      CREATE TABLE partes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha_creacion INTEGER NOT NULL,
        fecha_modificacion INTEGER NOT NULL,
        estado TEXT NOT NULL CHECK (estado IN ('BORRADOR', 'GENERADO')),
        oficial_id INTEGER REFERENCES oficiales(id) ON DELETE SET NULL,
        nombre_oficial_snapshot TEXT NOT NULL,
        nombre_controlador_snapshot TEXT NOT NULL,
        efectivo INTEGER NOT NULL DEFAULT 0 CHECK (efectivo >= 0),
        guardias INTEGER NOT NULL DEFAULT 0 CHECK (guardias >= 0),
        permisos INTEGER NOT NULL DEFAULT 0 CHECK (permisos >= 0),
        faltan INTEGER NOT NULL DEFAULT 0 CHECK (faltan >= 0),
        asisten INTEGER NOT NULL DEFAULT 0 CHECK (asisten >= 0),
        no_forman INTEGER NOT NULL DEFAULT 0 CHECK (no_forman >= 0),
        forman INTEGER NOT NULL DEFAULT 0 CHECK (forman >= 0),
        total INTEGER NOT NULL DEFAULT 0 CHECK (total >= 0)
      )''');
    batch.execute('CREATE INDEX idx_partes_fecha ON partes(fecha_creacion)');
    batch.execute('CREATE INDEX idx_partes_estado ON partes(estado)');

    batch.execute('''
      CREATE TABLE detalle_parte (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parte_id INTEGER NOT NULL REFERENCES partes(id) ON DELETE CASCADE,
        estudiante_id INTEGER REFERENCES estudiantes(id) ON DELETE SET NULL,
        nombre_estudiante_snapshot TEXT NOT NULL,
        nombre_grupo_snapshot TEXT NOT NULL,
        orden_grupo_snapshot INTEGER NOT NULL,
        situacion TEXT NOT NULL DEFAULT 'FORMA'
          CHECK (situacion IN ('FORMA', 'FALTA', 'PERMISO', 'GUARDIA', 'NO_FORMA')),
        UNIQUE (parte_id, estudiante_id)
      )''');
    batch.execute('CREATE INDEX idx_detalle_parte ON detalle_parte(parte_id)');
    batch.execute(
      'CREATE INDEX idx_detalle_estudiante ON detalle_parte(estudiante_id)',
    );
    await batch.commit(noResult: true);
  }
}
