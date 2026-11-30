import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import '../services/campo_api.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'orden_detalle_screen.dart';

class OrdenesScreen extends StatefulWidget {
  const OrdenesScreen({super.key, required this.perfil});

  final Perfil perfil;

  @override
  State<OrdenesScreen> createState() => _OrdenesScreenState();
}

class _OrdenesScreenState extends State<OrdenesScreen> {
  late final CampoApi _api = CampoApi(Supabase.instance.client);
  List<Orden> _ordenes = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await _api.fetchOrdenesAbiertas();
      if (!mounted) return;
      setState(() {
        _ordenes = lista;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _salir() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis órdenes'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _salir,
            icon: const Icon(Icons.logout, size: 28),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: SinsaColors.navy,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Text(
              'Hola, ${widget.perfil.nombre}',
              style: textTheme.bodyLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: _cargando
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: CircularProgressIndicator()),
                      ],
                    )
                  : _error != null
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            Text(
                              _error!,
                              style: textTheme.bodyLarge?.copyWith(
                                color: const Color(0xFFB71C1C),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _cargar,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        )
                      : _ordenes.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 80),
                                Center(
                                  child: Text(
                                    'No tienes órdenes abiertas\n(ASIGNADA / EN_SITIO).',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyLarge,
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: _ordenes.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                final o = _ordenes[i];
                                DateTime? fecha;
                                try {
                                  fecha = DateTime.parse(o.fechaProgramada);
                                } catch (_) {}
                                return Card(
                                  elevation: 0,
                                  color: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: const BorderSide(
                                      color: Color(0xFFCBD5E1),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => OrdenDetalleScreen(
                                            ordenId: o.id,
                                          ),
                                        ),
                                      );
                                      await _cargar();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  o.folio,
                                                  style: textTheme.titleLarge,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorEstado(o.estado),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  etiquetaEstado(o.estado),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            o.planta?.nombre ?? 'Sin planta',
                                            style: textTheme.bodyLarge?.copyWith(
                                              color: SinsaColors.navy,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            fecha != null
                                                ? fmt.format(fecha)
                                                : o.fechaProgramada,
                                            style: textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: 14),
                                          // Toque 1 de ≤3: abrir detalle → check-in.
                                          SizedBox(
                                            width: double.infinity,
                                            child: FilledButton(
                                              onPressed: () async {
                                                await Navigator.of(context)
                                                    .push(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        OrdenDetalleScreen(
                                                      ordenId: o.id,
                                                    ),
                                                  ),
                                                );
                                                await _cargar();
                                              },
                                              child: Text(
                                                o.estado == 'ASIGNADA'
                                                    ? 'Abrir · registrar llegada'
                                                    : 'Abrir orden',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
