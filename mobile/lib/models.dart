class Perfil {
  Perfil({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
  });

  final String id;
  final String nombre;
  final String correo;
  final String rol;

  factory Perfil.fromJson(Map<String, dynamic> json) {
    return Perfil(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      correo: json['correo'] as String,
      rol: json['rol'] as String,
    );
  }

  bool get esTecnico => rol == 'TECNICO';
}

class PlantaResumen {
  PlantaResumen({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.latitud,
    required this.longitud,
    required this.geocercaMetros,
  });

  final String id;
  final String nombre;
  final String direccion;
  final double latitud;
  final double longitud;
  final int geocercaMetros;

  factory PlantaResumen.fromJson(Map<String, dynamic> json) {
    return PlantaResumen(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      direccion: json['direccion'] as String,
      latitud: (json['latitud'] as num).toDouble(),
      longitud: (json['longitud'] as num).toDouble(),
      geocercaMetros: (json['geocerca_metros'] as num?)?.toInt() ?? 150,
    );
  }
}

class Orden {
  Orden({
    required this.id,
    required this.folio,
    required this.descripcion,
    required this.fechaProgramada,
    required this.estado,
    required this.tempMaxC,
    required this.tempMinC,
    required this.probabilidadLluvia,
    required this.pronosticoDisponible,
    required this.horaLlegada,
    required this.horaCierre,
    required this.notas,
    required this.planta,
  });

  final String id;
  final String folio;
  final String descripcion;
  final String fechaProgramada;
  final String estado;
  final double? tempMaxC;
  final double? tempMinC;
  final int? probabilidadLluvia;
  final bool pronosticoDisponible;
  final String? horaLlegada;
  final String? horaCierre;
  final String? notas;
  final PlantaResumen? planta;

  factory Orden.fromJson(Map<String, dynamic> json) {
    final plantaJson = json['planta'] ?? json['plantas'];
    return Orden(
      id: json['id'] as String,
      folio: json['folio'] as String,
      descripcion: json['descripcion'] as String,
      fechaProgramada: json['fecha_programada'] as String,
      estado: json['estado'] as String,
      tempMaxC: (json['temp_max_c'] as num?)?.toDouble(),
      tempMinC: (json['temp_min_c'] as num?)?.toDouble(),
      probabilidadLluvia: (json['probabilidad_lluvia'] as num?)?.toInt(),
      pronosticoDisponible: json['pronostico_disponible'] as bool? ?? false,
      horaLlegada: json['hora_llegada'] as String?,
      horaCierre: json['hora_cierre'] as String?,
      notas: json['notas'] as String?,
      planta: plantaJson is Map<String, dynamic>
          ? PlantaResumen.fromJson(plantaJson)
          : null,
    );
  }
}

class Evidencia {
  Evidencia({
    required this.id,
    required this.etiqueta,
    required this.storagePath,
  });

  final String id;
  final String etiqueta;
  final String storagePath;

  factory Evidencia.fromJson(Map<String, dynamic> json) {
    return Evidencia(
      id: json['id'] as String,
      etiqueta: json['etiqueta'] as String,
      storagePath: json['storage_path'] as String,
    );
  }
}
