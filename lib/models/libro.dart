/// Estados posibles de lectura de un libro.
class EstadoLibro {
  static const quieroLeer = 'quiero_leer';
  static const leyendo = 'leyendo';
  static const leido = 'leido';

  static const todos = [quieroLeer, leyendo, leido];

  static String etiqueta(String e) {
    switch (e) {
      case leyendo:
        return 'Leyendo';
      case leido:
        return 'Leído';
      default:
        return 'Quiero leer';
    }
  }
}

/// Modelo de la tabla `libros`.
class Libro {
  final int? id;
  final String titulo;
  final String autor;
  final String genero;
  final int anioPublicacion;
  final int paginasTotal;
  final int paginaActual;
  final int calificacion; // 0 - 5
  final String estado;
  final String resena;
  final String portadaUrl;
  final bool favorito;
  final DateTime fechaRegistro;
  final DateTime? fechaRecordatorio;

  const Libro({
    this.id,
    required this.titulo,
    required this.autor,
    this.genero = 'General',
    this.anioPublicacion = 0,
    this.paginasTotal = 0,
    this.paginaActual = 0,
    this.calificacion = 0,
    this.estado = EstadoLibro.quieroLeer,
    this.resena = '',
    this.portadaUrl = '',
    this.favorito = false,
    required this.fechaRegistro,
    this.fechaRecordatorio,
  });

  /// Progreso de lectura entre 0.0 y 1.0.
  double get progreso {
    if (paginasTotal <= 0) return estado == EstadoLibro.leido ? 1 : 0;
    return (paginaActual / paginasTotal).clamp(0.0, 1.0);
  }

  Libro copyWith({
    int? id,
    String? titulo,
    String? autor,
    String? genero,
    int? anioPublicacion,
    int? paginasTotal,
    int? paginaActual,
    int? calificacion,
    String? estado,
    String? resena,
    String? portadaUrl,
    bool? favorito,
    DateTime? fechaRegistro,
    DateTime? fechaRecordatorio,
    bool quitarRecordatorio = false,
  }) {
    return Libro(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      autor: autor ?? this.autor,
      genero: genero ?? this.genero,
      anioPublicacion: anioPublicacion ?? this.anioPublicacion,
      paginasTotal: paginasTotal ?? this.paginasTotal,
      paginaActual: paginaActual ?? this.paginaActual,
      calificacion: calificacion ?? this.calificacion,
      estado: estado ?? this.estado,
      resena: resena ?? this.resena,
      portadaUrl: portadaUrl ?? this.portadaUrl,
      favorito: favorito ?? this.favorito,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      fechaRecordatorio:
          quitarRecordatorio ? null : (fechaRecordatorio ?? this.fechaRecordatorio),
    );
  }

  /// Convierte el objeto a un Map para insertarlo/actualizarlo en SQLite.
  Map<String, Object?> toMap() => {
        'id': id,
        'titulo': titulo,
        'autor': autor,
        'genero': genero,
        'anioPublicacion': anioPublicacion,
        'paginasTotal': paginasTotal,
        'paginaActual': paginaActual,
        'calificacion': calificacion,
        'estado': estado,
        'resena': resena,
        'portadaUrl': portadaUrl,
        'favorito': favorito ? 1 : 0,
        'fechaRegistro': fechaRegistro.toIso8601String(),
        'fechaRecordatorio': fechaRecordatorio?.toIso8601String(),
      };

  /// Construye un Libro desde una fila de SQLite.
  factory Libro.fromMap(Map<String, Object?> m) => Libro(
        id: m['id'] as int?,
        titulo: (m['titulo'] ?? '') as String,
        autor: (m['autor'] ?? '') as String,
        genero: (m['genero'] ?? 'General') as String,
        anioPublicacion: (m['anioPublicacion'] ?? 0) as int,
        paginasTotal: (m['paginasTotal'] ?? 0) as int,
        paginaActual: (m['paginaActual'] ?? 0) as int,
        calificacion: (m['calificacion'] ?? 0) as int,
        estado: (m['estado'] ?? EstadoLibro.quieroLeer) as String,
        resena: (m['resena'] ?? '') as String,
        portadaUrl: (m['portadaUrl'] ?? '') as String,
        favorito: ((m['favorito'] ?? 0) as int) == 1,
        fechaRegistro: DateTime.tryParse((m['fechaRegistro'] ?? '') as String) ??
            DateTime.now(),
        fechaRecordatorio: m['fechaRecordatorio'] == null
            ? null
            : DateTime.tryParse(m['fechaRecordatorio'] as String),
      );
}
