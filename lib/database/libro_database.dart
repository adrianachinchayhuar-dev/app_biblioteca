import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/libro.dart';

/// Orden disponible para la biblioteca.
enum OrdenLibros { titulo, autor, calificacion, fecha }

/// Acceso a SQLite (singleton). Aquí está todo el CRUD:
/// create (insert), read/readAll (query), update, delete.
class LibroDatabase {
  LibroDatabase._();
  static final LibroDatabase instance = LibroDatabase._();

  static const _nombreBd = 'biblioteca.db';
  static const _tabla = 'libros';

  Database? _db;
  Future<Database>? _abriendo;

  /// Se incrementa cada vez que cambian los datos; las pantallas lo escuchan
  /// para refrescar sus listas automáticamente.
  final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  void _notificar() => cambios.value++;

  /// Obtiene la BD (la abre una sola vez, aunque se llame varias veces a la vez).
  Future<Database> get database async {
    if (_db != null) return _db!;
    _abriendo ??= _abrir();
    _db = await _abriendo;
    return _db!;
  }

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), _nombreBd);
    return openDatabase(
      ruta,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tabla (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            titulo TEXT NOT NULL,
            autor TEXT NOT NULL,
            genero TEXT NOT NULL,
            anioPublicacion INTEGER NOT NULL DEFAULT 0,
            paginasTotal INTEGER NOT NULL DEFAULT 0,
            paginaActual INTEGER NOT NULL DEFAULT 0,
            calificacion INTEGER NOT NULL DEFAULT 0,
            estado TEXT NOT NULL,
            resena TEXT NOT NULL DEFAULT '',
            portadaUrl TEXT NOT NULL DEFAULT '',
            favorito INTEGER NOT NULL DEFAULT 0,
            fechaRegistro TEXT NOT NULL,
            fechaRecordatorio TEXT
          )
        ''');
        // Precarga de 12 libros la primera vez que se crea la BD.
        final batch = db.batch();
        for (final l in _semilla()) {
          batch.insert(_tabla, l.toMap()..remove('id'));
        }
        await batch.commit(noResult: true);
      },
    );
  }

  // ───────────────────────── CREATE ─────────────────────────
  /// INSERT: guarda un libro nuevo y devuelve su id.
  Future<int> create(Libro libro) async {
    try {
      final db = await database;
      final id = await db.insert(_tabla, libro.toMap()..remove('id'));
      _notificar();
      return id;
    } catch (e) {
      debugPrint('Error al crear libro: $e');
      rethrow;
    }
  }

  // ───────────────────────── READ ─────────────────────────
  /// QUERY: un libro por id.
  Future<Libro?> read(int id) async {
    try {
      final db = await database;
      final filas = await db.query(_tabla, where: 'id = ?', whereArgs: [id], limit: 1);
      return filas.isEmpty ? null : Libro.fromMap(filas.first);
    } catch (e) {
      debugPrint('Error al leer libro: $e');
      return null;
    }
  }

  /// QUERY: todos los libros con filtros opcionales (estado, género,
  /// búsqueda por título/autor, solo favoritos) y orden.
  Future<List<Libro>> readAll({
    String? estado,
    String? genero,
    String? busqueda,
    bool soloFavoritos = false,
    OrdenLibros orden = OrdenLibros.fecha,
  }) async {
    try {
      final db = await database;
      final where = <String>[];
      final args = <Object?>[];
      if (estado != null) {
        where.add('estado = ?');
        args.add(estado);
      }
      if (genero != null) {
        where.add('genero = ?');
        args.add(genero);
      }
      if (soloFavoritos) where.add('favorito = 1');
      if (busqueda != null && busqueda.trim().isNotEmpty) {
        where.add('(titulo LIKE ? OR autor LIKE ?)');
        final q = '%${busqueda.trim()}%';
        args..add(q)..add(q);
      }
      final orderBy = switch (orden) {
        OrdenLibros.titulo => 'titulo COLLATE NOCASE ASC',
        OrdenLibros.autor => 'autor COLLATE NOCASE ASC',
        OrdenLibros.calificacion => 'calificacion DESC, titulo COLLATE NOCASE ASC',
        OrdenLibros.fecha => 'fechaRegistro DESC, id DESC',
      };
      final filas = await db.query(
        _tabla,
        where: where.isEmpty ? null : where.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: orderBy,
      );
      return filas.map(Libro.fromMap).toList();
    } catch (e) {
      debugPrint('Error al listar libros: $e');
      return [];
    }
  }

  /// Búsqueda rápida por título o autor.
  Future<List<Libro>> buscar(String texto) => readAll(busqueda: texto);

  /// Libros con recordatorio programado (para el calendario).
  Future<List<Libro>> conRecordatorio() async {
    try {
      final db = await database;
      final filas = await db.query(_tabla,
          where: 'fechaRecordatorio IS NOT NULL', orderBy: 'fechaRecordatorio ASC');
      return filas.map(Libro.fromMap).toList();
    } catch (e) {
      debugPrint('Error al leer recordatorios: $e');
      return [];
    }
  }

  /// Géneros distintos existentes (para los chips de filtro).
  Future<List<String>> generos() async {
    try {
      final db = await database;
      final filas = await db.rawQuery(
          'SELECT DISTINCT genero FROM $_tabla ORDER BY genero COLLATE NOCASE');
      return filas.map((f) => f['genero'] as String).toList();
    } catch (e) {
      return [];
    }
  }

  // ───────────────────────── UPDATE ─────────────────────────
  /// UPDATE: actualiza un libro existente.
  Future<int> update(Libro libro) async {
    try {
      final db = await database;
      final n = await db.update(_tabla, libro.toMap()..remove('id'),
          where: 'id = ?', whereArgs: [libro.id]);
      _notificar();
      return n;
    } catch (e) {
      debugPrint('Error al actualizar libro: $e');
      rethrow;
    }
  }

  /// UPDATE parcial: cambia solo el favorito.
  Future<void> cambiarFavorito(int id, bool valor) async {
    try {
      final db = await database;
      await db.update(_tabla, {'favorito': valor ? 1 : 0},
          where: 'id = ?', whereArgs: [id]);
      _notificar();
    } catch (e) {
      debugPrint('Error al cambiar favorito: $e');
    }
  }

  /// UPDATE parcial: guarda o borra la fecha del recordatorio.
  Future<void> guardarRecordatorio(int id, DateTime? fecha) async {
    try {
      final db = await database;
      await db.update(_tabla, {'fechaRecordatorio': fecha?.toIso8601String()},
          where: 'id = ?', whereArgs: [id]);
      _notificar();
    } catch (e) {
      debugPrint('Error al guardar recordatorio: $e');
    }
  }

  // ───────────────────────── DELETE ─────────────────────────
  /// DELETE: elimina un libro por id.
  Future<int> delete(int id) async {
    try {
      final db = await database;
      final n = await db.delete(_tabla, where: 'id = ?', whereArgs: [id]);
      _notificar();
      return n;
    } catch (e) {
      debugPrint('Error al eliminar libro: $e');
      rethrow;
    }
  }

  // ───────────────────────── ESTADÍSTICAS ─────────────────────────
  Future<int> total() async {
    try {
      final db = await database;
      return Sqflite.firstIntValue(
              await db.rawQuery('SELECT COUNT(*) FROM $_tabla')) ??
          0;
    } catch (e) {
      return 0;
    }
  }

  /// Cantidad de libros por estado: {'leyendo': 2, ...}.
  Future<Map<String, int>> conteoPorEstado() async {
    final r = {for (final e in EstadoLibro.todos) e: 0};
    try {
      final db = await database;
      final filas = await db
          .rawQuery('SELECT estado, COUNT(*) c FROM $_tabla GROUP BY estado');
      for (final f in filas) {
        r[f['estado'] as String] = f['c'] as int;
      }
    } catch (e) {
      debugPrint('Error estadísticas estado: $e');
    }
    return r;
  }

  /// Cantidad de libros por género, de mayor a menor.
  Future<Map<String, int>> conteoPorGenero() async {
    final r = <String, int>{};
    try {
      final db = await database;
      final filas = await db.rawQuery(
          'SELECT genero, COUNT(*) c FROM $_tabla GROUP BY genero ORDER BY c DESC, genero');
      for (final f in filas) {
        r[f['genero'] as String] = f['c'] as int;
      }
    } catch (e) {
      debugPrint('Error estadísticas género: $e');
    }
    return r;
  }

  // ───────────────────────── SEMILLA ─────────────────────────
  static String _portada(String isbn) =>
      'https://covers.openlibrary.org/b/isbn/$isbn-L.jpg';

  static List<Libro> _semilla() {
    final ahora = DateTime.now();
    Libro l(int dias, String t, String a, String g, int anio, int pags, int actual,
            int cal, String estado, String isbn, String resena,
            {bool fav = false}) =>
        Libro(
          titulo: t,
          autor: a,
          genero: g,
          anioPublicacion: anio,
          paginasTotal: pags,
          paginaActual: actual,
          calificacion: cal,
          estado: estado,
          resena: resena,
          portadaUrl: _portada(isbn),
          favorito: fav,
          fechaRegistro: ahora.subtract(Duration(days: dias)),
        );

    return [
      l(1, 'Cien años de soledad', 'Gabriel García Márquez', 'Realismo mágico', 1967,
          471, 188, 0, EstadoLibro.leyendo, '9780060883287',
          'La saga de los Buendía en Macondo: una obra maestra del realismo mágico.',
          fav: true),
      l(2, 'Dune', 'Frank Herbert', 'Ciencia ficción', 1965, 688, 0, 0,
          EstadoLibro.quieroLeer, '9780441172719',
          'Épica de poder, ecología y destino en el planeta desértico Arrakis.'),
      l(3, '1984', 'George Orwell', 'Distopía', 1949, 328, 328, 5, EstadoLibro.leido,
          '9780451524935',
          'Una advertencia inquietante y vigente sobre la vigilancia y la verdad.',
          fav: true),
      l(4, 'El Hobbit', 'J. R. R. Tolkien', 'Fantasía', 1937, 310, 310, 5,
          EstadoLibro.leido, '9780547928227',
          'Una aventura cálida y luminosa que da inicio a la Tierra Media.'),
      l(5, 'Sapiens', 'Yuval Noah Harari', 'Historia', 2011, 498, 120, 0,
          EstadoLibro.leyendo, '9780062316110',
          'Un recorrido provocador por la historia de la humanidad.'),
      l(6, 'Hábitos atómicos', 'James Clear', 'Desarrollo personal', 2018, 320, 0, 0,
          EstadoLibro.quieroLeer, '9780735211292',
          'Pequeños cambios, resultados extraordinarios.'),
      l(7, 'Orgullo y prejuicio', 'Jane Austen', 'Romance', 1813, 432, 432, 4,
          EstadoLibro.leido, '9780141439518',
          'Ingenio, sociedad y un romance inolvidable.'),
      l(8, 'El alquimista', 'Paulo Coelho', 'Ficción', 1988, 208, 0, 0,
          EstadoLibro.quieroLeer, '9780062315007',
          'La fábula de un pastor que persigue su leyenda personal.'),
      l(9, 'El principito', 'Antoine de Saint-Exupéry', 'Fábula', 1943, 96, 96, 5,
          EstadoLibro.leido, '9780156012195',
          'Lo esencial es invisible a los ojos.',
          fav: true),
      l(10, 'La ladrona de libros', 'Markus Zusak', 'Novela histórica', 2005, 552, 0,
          0, EstadoLibro.quieroLeer, '9780375842207',
          'La Alemania nazi narrada por la Muerte, a través de los libros.'),
      l(11, 'El código Da Vinci', 'Dan Brown', 'Thriller', 2003, 489, 489, 3,
          EstadoLibro.leido, '9780307474278',
          'Un thriller trepidante de símbolos y secretos.'),
      l(12, 'Matar a un ruiseñor', 'Harper Lee', 'Clásico', 1960, 336, 90, 0,
          EstadoLibro.leyendo, '9780061120084',
          'Justicia e inocencia vistas por los ojos de una niña.'),
    ];
  }
}
