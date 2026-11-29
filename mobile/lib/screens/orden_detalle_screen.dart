import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../geo_utils.dart';
import '../models.dart';
import '../services/campo_api.dart';
import '../theme.dart';

class OrdenDetalleScreen extends StatefulWidget {
  const OrdenDetalleScreen({super.key, required this.ordenId});

  final String ordenId;

  @override
  State<OrdenDetalleScreen> createState() => _OrdenDetalleScreenState();
}

class _OrdenDetalleScreenState extends State<OrdenDetalleScreen> {
  late final CampoApi _api = CampoApi(Supabase.instance.client);
  Orden? _orden;
  List<Evidencia> _evidencias = [];
  bool _cargando = true;
  bool _trabajando = false;
  String? _error;
  double? _distanciaM;
  final _notas = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final orden = await _api.fetchOrden(widget.ordenId);
      final evidencias = await _api.fetchEvidencias(widget.ordenId);
      if (!mounted) return;
      setState(() {
        _orden = orden;
        _evidencias = evidencias;
        _notas.text = orden.notas ?? '';
        _cargando = false;
      });
      await _actualizarDistancia();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _actualizarDistancia() async {
    final planta = _orden?.planta;
    if (planta == null) return;
    try {
      final permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final d = distanciaMetros(
        lat1: pos.latitude,
        lng1: pos.longitude,
        lat2: planta.latitud,
        lng2: planta.longitud,
      );
      if (!mounted) return;
      setState(() => _distanciaM = d);
    } catch (_) {
      // Sin GPS aún (emulador sin ubicación).
    }
  }

  Future<void> _checkIn() async {
    final orden = _orden;
    final planta = orden?.planta;
    if (orden == null || planta == null) return;

    setState(() {
      _trabajando = true;
      _error = null;
    });

    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        throw Exception('Activa el permiso de ubicación para el check-in.');
      }

      final service = await Geolocator.isLocationServiceEnabled();
      if (!service) {
        throw Exception('Activa el GPS del emulador/dispositivo.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final d = distanciaMetros(
        lat1: pos.latitude,
        lng1: pos.longitude,
        lat2: planta.latitud,
        lng2: planta.longitud,
      );
      setState(() => _distanciaM = d);

      if (d > planta.geocercaMetros) {
        throw Exception(
          'Estás a ${d.round()} m. Debes estar a ≤ ${planta.geocercaMetros} m.',
        );
      }

      await _api.checkIn(
        ordenId: orden.id,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      await _cargar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Llegada registrada · EN_SITIO')),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _tomarFoto(String etiqueta, {required ImageSource source}) async {
    final orden = _orden;
    if (orden == null) return;

    setState(() {
      _trabajando = true;
      _error = null;
    });

    try {
      // ignore: avoid_print
      print('[CampoServ] pickImage etiqueta=$etiqueta source=$source');
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        // Pre-compresión del picker; luego flutter_image_compress (RNF-09)
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (file == null) {
        // ignore: avoid_print
        print('[CampoServ] usuario canceló la cámara/galería');
        setState(() => _trabajando = false);
        return;
      }
      final bytes = await file.readAsBytes();
      // ignore: avoid_print
      print('[CampoServ] foto local ${bytes.length} bytes path=${file.path}');
      await _api.subirEvidencia(
        ordenId: orden.id,
        etiqueta: etiqueta,
        bytes: bytes,
        contentType: file.mimeType ?? 'image/jpeg',
      );
      await _cargar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Foto $etiqueta subida correctamente'),
          backgroundColor: const Color(0xFF059669),
        ),
      );
    } catch (e) {
      // ignore: avoid_print
      print('[CampoServ] ERROR subir foto: $e');
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() => _error = msg);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Reintentar',
            textColor: Colors.white,
            onPressed: () => _tomarFoto(etiqueta, source: source),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _cerrar() async {
    final orden = _orden;
    if (orden == null) return;
    final notas = _notas.text.trim();
    if (notas.length < 5) {
      setState(() => _error = 'Escribe notas del trabajo (mínimo 5 caracteres).');
      return;
    }
    final tieneAntes = _evidencias.any((e) => e.etiqueta == 'ANTES');
    final tieneDespues = _evidencias.any((e) => e.etiqueta == 'DESPUES');
    if (!tieneAntes || !tieneDespues) {
      setState(() => _error = 'Se requieren fotos Antes y Después.');
      return;
    }

    setState(() {
      _trabajando = true;
      _error = null;
    });
    try {
      await _api.cerrarOrden(ordenId: orden.id, notas: notas);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Orden completada')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(
        appBar: AppBar(title: const Text('Orden')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final orden = _orden;
    if (orden == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Orden')),
        body: Center(child: Text(_error ?? 'No encontrada')),
      );
    }

    final planta = orden.planta;
    final dentro = _distanciaM != null &&
        planta != null &&
        _distanciaM! <= planta.geocercaMetros;
    final fmtHora = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: Text(orden.folio)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorEstado(orden.estado).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  etiquetaEstado(orden.estado),
                  style: TextStyle(
                    color: colorEstado(orden.estado),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _card(
            title: 'Planta',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  planta?.nombre ?? '—',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SinsaColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  planta?.direccion ?? '—',
                  style: const TextStyle(color: SinsaColors.grey),
                ),
              ],
            ),
          ),
          _card(
            title: 'Descripción',
            child: Text(orden.descripcion),
          ),
          _card(
            title: 'Clima',
            child: orden.pronosticoDisponible
                ? Text(
                    'Máx ${orden.tempMaxC?.toStringAsFixed(0) ?? '—'} °C · '
                    'Mín ${orden.tempMinC?.toStringAsFixed(0) ?? '—'} °C · '
                    'Lluvia ${orden.probabilidadLluvia ?? '—'} %',
                  )
                : const Text('Pronóstico no disponible'),
          ),
          if (orden.estado == 'ASIGNADA') ...[
            _card(
              title: 'Check-in (geocerca ${planta?.geocercaMetros ?? 150} m)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _distanciaM == null
                        ? 'Distancia: aún sin GPS. Configura ubicación en el emulador.'
                        : 'Distancia actual: ${_distanciaM!.round()} m'
                            '${dentro ? ' · dentro de geocerca' : ' · fuera'}',
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _trabajando ? null : _actualizarDistancia,
                    child: const Text('Actualizar distancia'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: (_trabajando || !dentro) ? null : _checkIn,
                    child: const Text('Registrar llegada'),
                  ),
                ],
              ),
            ),
          ],
          if (orden.estado == 'EN_SITIO') ...[
            _card(
              title: 'Evidencias',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Antes: ${_evidencias.any((e) => e.etiqueta == 'ANTES') ? 'OK' : 'pendiente'} · '
                    'Después: ${_evidencias.any((e) => e.etiqueta == 'DESPUES') ? 'OK' : 'pendiente'}',
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _trabajando
                        ? null
                        : () => _tomarFoto('ANTES', source: ImageSource.camera),
                    child: const Text('Foto Antes (cámara)'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _trabajando
                        ? null
                        : () =>
                            _tomarFoto('ANTES', source: ImageSource.gallery),
                    child: const Text('Antes desde galería'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _trabajando
                        ? null
                        : () =>
                            _tomarFoto('DESPUES', source: ImageSource.camera),
                    child: const Text('Foto Después (cámara)'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _trabajando
                        ? null
                        : () =>
                            _tomarFoto('DESPUES', source: ImageSource.gallery),
                    child: const Text('Después desde galería'),
                  ),
                ],
              ),
            ),
            _card(
              title: 'Cerrar orden',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (orden.horaLlegada != null)
                    Text(
                      'Llegada: ${fmtHora.format(DateTime.parse(orden.horaLlegada!).toLocal())}',
                      style: const TextStyle(color: SinsaColors.grey),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notas,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Notas del trabajo',
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _trabajando ? null : _cerrar,
                    child: const Text('Completar orden'),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Card(
              color: const Color(0xFFFFEBEE),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFFB71C1C)),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _trabajando
                          ? null
                          : () => _tomarFoto(
                                'ANTES',
                                source: ImageSource.gallery,
                              ),
                      child: const Text('Reintentar (galería)'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_trabajando) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: SinsaColors.navy.withValues(alpha: 0.08)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: SinsaColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
