import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import 'ordenes_screen.dart';

class OrdenDetalleScreen extends StatefulWidget {
  final String ordenId;
  const OrdenDetalleScreen({super.key, required this.ordenId});

  @override
  State<OrdenDetalleScreen> createState() => _OrdenDetalleScreenState();
}

class _OrdenDetalleScreenState extends State<OrdenDetalleScreen> {
  Map<String, dynamic>? _orden;
  List<Map<String, dynamic>> _fotos = [];
  String? _errorCarga;
  bool _ocupado = false;

  // Ubicación en vivo
  StreamSubscription<Position>? _sub;
  Position? _pos;
  String? _errorGps;

  final _notas = TextEditingController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _cargar();
    _iniciarGps();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _notas.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _planta => _orden!['planta'] as Map<String, dynamic>;
  double get _lat => (_planta['latitud'] as num).toDouble();
  double get _lng => (_planta['longitud'] as num).toDouble();
  double get _radio => (_planta['radio_m'] as num).toDouble();

  double? get _distancia => _pos == null
      ? null
      : Geolocator.distanceBetween(_pos!.latitude, _pos!.longitude, _lat, _lng);

  Future<void> _cargar() async {
    try {
      final o = await supabase
          .from('ordenes')
          .select('*, planta:plantas(*)')
          .eq('id', widget.ordenId)
          .single();
      final ev = await supabase
          .from('evidencias')
          .select('id, etiqueta, storage_path')
          .eq('orden_id', widget.ordenId);
      final fotos = <Map<String, dynamic>>[];
      for (final e in ev) {
        String? url;
        try {
          url = await supabase.storage.from('evidencias').createSignedUrl(e['storage_path'] as String, 3600);
        } catch (_) {}
        fotos.add({...e, 'url': url});
      }
      if (!mounted) return;
      setState(() {
        _orden = o;
        _fotos = fotos;
        _errorCarga = null;
      });
    } catch (_) {
      if (mounted) setState(() => _errorCarga = 'No se pudo cargar la orden. Revisa tu conexión.');
    }
  }

  Future<void> _iniciarGps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _errorGps = 'Activa el GPS del teléfono para registrar tu llegada.');
        return;
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        setState(() => _errorGps = 'Sin permiso de ubicación. Actívalo en Ajustes del teléfono para registrar tu llegada.');
        return;
      }
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
      ).listen(
        (p) {
          if (mounted) setState(() {
            _pos = p;
            _errorGps = null;
          });
        },
        onError: (_) {
          if (mounted) setState(() => _errorGps = 'No se pudo obtener tu ubicación.');
        },
      );
      final inicial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) setState(() => _pos ??= inicial);
    } catch (_) {
      if (mounted) setState(() => _errorGps ??= 'No se pudo obtener tu ubicación.');
    }
  }

  void _aviso(String texto, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ));
  }

  String _mensaje(Object e) {
    if (e is PostgrestException) return e.message;
    return 'Sin conexión o error de red. Intenta de nuevo.';
  }

  Future<void> _registrarLlegada() async {
    final p = _pos;
    if (p == null) return;
    setState(() => _ocupado = true);
    try {
      await supabase.rpc('registrar_llegada', params: {
        'p_orden': widget.ordenId,
        'p_lat': p.latitude,
        'p_lng': p.longitude,
      });
      _aviso('Llegada registrada');
      await _cargar();
    } catch (e) {
      _aviso(_mensaje(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _tomarFoto(String etiqueta) async {
    final img = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 70, // compresión antes de subir (≤ 5 MB del bucket)
    );
    if (img == null) return;
    setState(() => _ocupado = true);
    try {
      final bytes = await img.readAsBytes();
      final ruta = '${widget.ordenId}/${DateTime.now().millisecondsSinceEpoch}_${etiqueta.toLowerCase()}.jpg';
      await supabase.storage.from('evidencias').uploadBinary(
            ruta,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      await supabase.from('evidencias').insert({
        'orden_id': widget.ordenId,
        'etiqueta': etiqueta,
        'storage_path': ruta,
      });
      _aviso('Foto guardada');
      await _cargar();
    } catch (e) {
      _aviso('No se pudo subir la foto. ${_mensaje(e)}', error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _cerrar() async {
    setState(() => _ocupado = true);
    try {
      await supabase.rpc('cerrar_orden', params: {
        'p_orden': widget.ordenId,
        'p_notas': _notas.text.trim(),
      });
      _aviso('Orden cerrada');
      await _cargar();
    } catch (e) {
      _aviso(_mensaje(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  int _cuenta(String etiqueta) => _fotos.where((f) => f['etiqueta'] == etiqueta).length;

  @override
  Widget build(BuildContext context) {
    final o = _orden;
    return Scaffold(
      appBar: AppBar(title: Text(o == null ? 'Orden' : folioTexto(o['folio'] as int))),
      body: _errorCarga != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_errorCarga!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
                ]),
              ),
            )
          : o == null
              ? const Center(child: CircularProgressIndicator())
              : _contenido(o),
    );
  }

  Widget _contenido(Map<String, dynamic> o) {
    final estado = o['estado'] as String;
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            Chip(
              label: Text(estadosTexto[estado] ?? estado, style: const TextStyle(color: Colors.white)),
              backgroundColor: estadosColor[estado],
            ),
          ]),
          Text(_planta['nombre'] as String, style: Theme.of(context).textTheme.titleLarge),
          Text('${_planta['cliente']}'),
          const SizedBox(height: 4),
          Text(_planta['direccion'] as String),
          const SizedBox(height: 4),
          Text('Programada: ${fechaTexto(o['fecha_programada'] as String)}'),
          const SizedBox(height: 8),
          Text(o['descripcion'] as String),
          const SizedBox(height: 8),
          _clima(o),
          const SizedBox(height: 12),
          SizedBox(height: 200, child: _mapa()),
          const SizedBox(height: 16),
          if (estado == 'ASIGNADA') _bloqueLlegada(),
          if (estado == 'EN_SITIO') _bloqueTrabajo(),
          if (estado == 'COMPLETADA') ...[
            const Text('Orden completada. Gracias.', style: TextStyle(fontWeight: FontWeight.bold)),
            if (o['notas'] != null) Text('Notas: ${o['notas']}'),
          ],
          if (estado == 'CANCELADA') Text('Cancelada: ${o['motivo_cancelacion'] ?? ''}'),
          if (_fotos.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in _fotos)
                if (f['url'] != null)
                  Column(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(f['url'] as String, width: 100, height: 100, fit: BoxFit.cover),
                    ),
                    Text(f['etiqueta'] == 'ANTES' ? 'Antes' : 'Después',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _clima(Map<String, dynamic> o) {
    final p = o['pronostico'];
    if (p is Map && p['disponible'] == true) {
      return Text(
        'Clima (${p['fecha']}): ${p['tmin']} a ${p['tmax']} °C, lluvia ${p['lluvia'] ?? '—'} %',
      );
    }
    return const Text('Clima: pronóstico no disponible');
  }

  Widget _mapa() {
    final centro = LatLng(_lat, _lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FlutterMap(
        options: MapOptions(initialCenter: centro, initialZoom: 16),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'mx.camposerv.app',
          ),
          CircleLayer(circles: [
            CircleMarker(
              point: centro,
              radius: _radio,
              useRadiusInMeter: true,
              color: Colors.blue.withOpacity(0.15),
              borderColor: Colors.blue,
              borderStrokeWidth: 2,
            ),
          ]),
          MarkerLayer(markers: [
            Marker(point: centro, width: 40, height: 40, child: const Icon(Icons.location_on, color: Colors.red, size: 36)),
            if (_pos != null)
              Marker(
                point: LatLng(_pos!.latitude, _pos!.longitude),
                width: 24,
                height: 24,
                child: const Icon(Icons.my_location, color: Colors.blue),
              ),
          ]),
          const SimpleAttributionWidget(source: Text('© OpenStreetMap')),
        ],
      ),
    );
  }

  Widget _bloqueLlegada() {
    final d = _distancia;
    final dentro = d != null && d <= _radio;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_errorGps != null)
        Text(_errorGps!, style: TextStyle(color: Theme.of(context).colorScheme.error))
      else if (d == null)
        const Text('Buscando tu ubicación…')
      else
        Text(
          dentro
              ? 'Estás en la planta (a ${d.round()} m).'
              : 'Estás a ${d.round()} m de la planta. Debes estar a ${_radio.round()} m o menos para registrar tu llegada.',
          style: TextStyle(fontWeight: FontWeight.w600, color: dentro ? Colors.green[800] : Colors.orange[900]),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: (dentro && !_ocupado) ? _registrarLlegada : null,
        icon: const Icon(Icons.login),
        label: Text(_ocupado ? 'Registrando…' : 'Registrar llegada'),
      ),
    ]);
  }

  Widget _bloqueTrabajo() {
    final listo = _cuenta('ANTES') > 0 && _cuenta('DESPUES') > 0 && _notas.text.trim().isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
        onPressed: _ocupado ? null : () => _tomarFoto('ANTES'),
        icon: const Icon(Icons.photo_camera),
        label: Text('Foto ANTES (${_cuenta('ANTES')})'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _ocupado ? null : () => _tomarFoto('DESPUES'),
        icon: const Icon(Icons.photo_camera),
        label: Text('Foto DESPUÉS (${_cuenta('DESPUES')})'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _notas,
        maxLines: 4,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Notas del trabajo realizado',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: (listo && !_ocupado) ? _cerrar : null,
        icon: const Icon(Icons.check_circle),
        label: Text(_ocupado ? 'Procesando…' : 'Cerrar orden'),
      ),
      if (!listo)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Para cerrar necesitas al menos una foto antes, una después y las notas.',
              style: TextStyle(fontSize: 12)),
        ),
    ]);
  }
}
