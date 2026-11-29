import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'models.dart';
import 'screens/login_screen.dart';
import 'screens/ordenes_screen.dart';
import 'services/campo_api.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );
  runApp(const CampoServApp());
}

class CampoServApp extends StatelessWidget {
  const CampoServApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampoServ',
      debugShowCheckedModeBanner: false,
      theme: buildCampoServTheme(),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  late Future<Perfil?> _future;

  @override
  void initState() {
    super.initState();
    _future = _resolverSesion();
  }

  Future<Perfil?> _resolverSesion() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return null;
    final perfil = await CampoApi(Supabase.instance.client).fetchMiPerfil();
    if (perfil == null || !perfil.esTecnico) {
      await Supabase.instance.client.auth.signOut();
      return null;
    }
    return perfil;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Perfil?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final perfil = snap.data;
        if (perfil == null) return const LoginScreen();
        return OrdenesScreen(perfil: perfil);
      },
    );
  }
}
