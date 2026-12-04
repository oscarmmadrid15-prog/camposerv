import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../main.dart';
import 'orden_detalle_screen.dart';

const estadosTexto = {
  'ASIGNADA': 'Asignada',
  'EN_SITIO': 'En sitio',
  'COMPLETADA': 'Completada',
  'CANCELADA': 'Cancelada',
};
const estadosColor = {
  'ASIGNADA': Color(0xFF1D4ED8),
  'EN_SITIO': Color(0xFFEA580C),
  'COMPLETADA': Color(0xFF15803D),
  'CANCELADA': Color(0xFF64748B),
};

String folioTexto(int n) => 'OS-${n.toString().padLeft(4, '0')}';
String fechaTexto(String iso) =>
    DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(iso).toLocal());

class OrdenesScreen extends StatefulWidget {
  const OrdenesScreen({super.key});

  @override
  State<OrdenesScreen> createState() => _OrdenesScreenState();
}

class _OrdenesScreenState extends State<OrdenesScreen> {
  List<Map<String, dynamic>> _ordenes = [];
  bool _cargando = true;
  String? _error;
  String? _nombre;
  bool _sinPermiso = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final uid = supabase.auth.currentUser!.id;
      final perfil = await supabase.from('profiles').select('nombre, rol').eq('id', uid).single();
      _nombre = perfil['nombre'] as String?;
      if (perfil['rol'] != 'tecnico') {
        setState(() {
          _sinPermiso = true;
          _cargando = false;
        });
        return;
      }
      final data = await supabase
          .from('ordenes')
          .select('id, folio, estado, descripcion, fecha_programada, planta:plantas(nombre, cliente, direccion)')
          .order('fecha_programada', ascending: true);
      setState(() {
        _ordenes = List<Map<String, dynamic>>.from(data)
            .where((o) => o['estado'] == 'ASIGNADA' || o['estado'] == 'EN_SITIO')
            .toList();
        _error = null;
        _cargando = false;
      });
    } catch (_) {
      setState(() {
        _error = 'No se pudieron cargar tus órdenes. Revisa tu conexión y desliza hacia abajo para reintentar.';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_nombre == null ? 'Mis órdenes' : 'Mis órdenes · $_nombre'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => supabase.auth.signOut(),
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_sinPermiso) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Esta app es solo para técnicos. El coordinador usa el panel web.',
              textAlign: TextAlign.center),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            )
          else if (_ordenes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text('No tienes órdenes asignadas por ahora.', textAlign: TextAlign.center),
            ),
          for (final o in _ordenes) _tarjeta(o),
        ],
      ),
    );
  }

  Widget _tarjeta(Map<String, dynamic> o) {
    final estado = o['estado'] as String;
    final planta = o['planta'] as Map<String, dynamic>?;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OrdenDetalleScreen(ordenId: o['id'] as String)),
          );
          _cargar();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(folioTexto(o['folio'] as int),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Chip(
                    label: Text(estadosTexto[estado] ?? estado,
                        style: const TextStyle(color: Colors.white, fontSize: 12)),
                    backgroundColor: estadosColor[estado],
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text(planta?['nombre'] ?? '', style: Theme.of(context).textTheme.titleMedium),
              Text(planta?['cliente'] ?? ''),
              const SizedBox(height: 6),
              Text(o['descripcion'] as String, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Text(fechaTexto(o['fecha_programada'] as String),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
