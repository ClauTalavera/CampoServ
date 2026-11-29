import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

class CampoApi {
  CampoApi(this._client);

  final SupabaseClient _client;

  void _log(String msg, [Object? error]) {
    developer.log(msg, name: 'CampoServ', error: error);
    // Visible en `flutter run` / Logcat
    // ignore: avoid_print
    print('[CampoServ] $msg${error != null ? ' | $error' : ''}');
  }

  Future<Perfil?> fetchMiPerfil() async {
    final rows = await _client.rpc('get_mi_perfil');
    if (rows is! List || rows.isEmpty) return null;
    return Perfil.fromJson(Map<String, dynamic>.from(rows.first as Map));
  }

  Future<List<Orden>> fetchOrdenesAbiertas() async {
    final data = await _client
        .from('ordenes')
        .select(
          '*, planta:plantas(id, nombre, direccion, latitud, longitud, geocerca_metros)',
        )
        .inFilter('estado', ['ASIGNADA', 'EN_SITIO'])
        .order('fecha_programada');

    return (data as List)
        .map((e) => Orden.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Orden> fetchOrden(String id) async {
    final data = await _client
        .from('ordenes')
        .select(
          '*, planta:plantas(id, nombre, direccion, latitud, longitud, geocerca_metros)',
        )
        .eq('id', id)
        .single();
    return Orden.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<Evidencia>> fetchEvidencias(String ordenId) async {
    final data = await _client
        .from('evidencias')
        .select('id, etiqueta, storage_path')
        .eq('orden_id', ordenId);
    return (data as List)
        .map((e) => Evidencia.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> checkIn({
    required String ordenId,
    required double lat,
    required double lng,
  }) async {
    await _client.from('ordenes').update({
      'estado': 'EN_SITIO',
      'hora_llegada': DateTime.now().toUtc().toIso8601String(),
      'lat_llegada': lat,
      'lng_llegada': lng,
    }).eq('id', ordenId);
  }

  /// Comprime JPEG (RNF-09) y sube a Storage + fila en evidencias.
  Future<void> subirEvidencia({
    required String ordenId,
    required String etiqueta,
    required Uint8List bytes,
    String? contentType,
  }) async {
    _log(
      'subirEvidencia inicio orden=$ordenId etiqueta=$etiqueta bytes=${bytes.length} mime=$contentType',
    );

    if (etiqueta != 'ANTES' && etiqueta != 'DESPUES') {
      throw Exception('Etiqueta de evidencia inválida: $etiqueta');
    }

    final comprimidos = await _comprimirJpeg(bytes);
    final path = '$ordenId/${etiqueta.toLowerCase()}.jpg';
    _log(
      'comprimido ${bytes.length} → ${comprimidos.length} bytes; path=$path',
    );

    try {
      await _client.storage.from('evidencias').uploadBinary(
            path,
            comprimidos,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );
      _log('Storage OK: $path');
    } on StorageException catch (e) {
      _log('StorageException status=${e.statusCode} msg=${e.message}', e);
      throw Exception(
        'No se pudo subir la foto al almacenamiento '
        '(${e.statusCode ?? 'sin código'}): ${e.message}. '
        'Revisa el bucket evidencias y las políticas RLS. Puedes reintentar.',
      );
    } catch (e) {
      _log('Error Storage genérico', e);
      throw Exception(
        'Error de red al subir la foto. Comprueba tu conexión e inténtalo de nuevo. ($e)',
      );
    }

    try {
      await _client.from('evidencias').upsert(
        {
          'orden_id': ordenId,
          'etiqueta': etiqueta,
          'storage_path': path,
        },
        onConflict: 'orden_id,etiqueta',
      );
      _log('Tabla evidencias OK: $etiqueta');
    } on PostgrestException catch (e) {
      _log('PostgrestException code=${e.code} msg=${e.message}', e);
      throw Exception(
        'La foto se subió, pero no se registró en la base de datos: ${e.message}. '
        'Reintenta. Si persiste, avisa al coordinador.',
      );
    } catch (e) {
      _log('Error tabla evidencias', e);
      throw Exception(
        'La foto se subió, pero falló el registro. Reintenta. ($e)',
      );
    }
  }

  Future<Uint8List> _comprimirJpeg(Uint8List original) async {
    try {
      final out = await FlutterImageCompress.compressWithList(
        original,
        minWidth: 1280,
        minHeight: 1280,
        quality: 70,
        format: CompressFormat.jpeg,
      );
      if (out.isEmpty) {
        _log('compresión devolvió vacío; uso original');
        return original;
      }
      return Uint8List.fromList(out);
    } catch (e) {
      _log('compresión falló; uso original', e);
      return original;
    }
  }

  Future<void> cerrarOrden({
    required String ordenId,
    required String notas,
  }) async {
    await _client.from('ordenes').update({
      'estado': 'COMPLETADA',
      'hora_cierre': DateTime.now().toUtc().toIso8601String(),
      'notas': notas,
    }).eq('id', ordenId);
  }
}
