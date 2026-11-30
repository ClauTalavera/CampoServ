import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/campo_api.dart';
import '../theme.dart';
import 'ordenes_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _correo = TextEditingController(text: 'tecnico1@sinsa.test');
  final _password = TextEditingController();
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final client = Supabase.instance.client;
      final res = await client.auth.signInWithPassword(
        email: _correo.text.trim(),
        password: _password.text,
      );

      if (res.session == null) {
        throw Exception('No se pudo iniciar sesión.');
      }

      final perfil = await CampoApi(client).fetchMiPerfil();
      if (perfil == null) {
        await client.auth.signOut();
        throw Exception('Tu cuenta no tiene perfil. Avisa al coordinador.');
      }
      if (!perfil.esTecnico) {
        await client.auth.signOut();
        throw Exception('Esta app es solo para técnicos. Usa el panel web.');
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrdenesScreen(perfil: perfil)),
      );
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 8,
                    width: 72,
                    decoration: BoxDecoration(
                      color: SinsaColors.green,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('CampoServ', style: textTheme.displayLarge),
                  const SizedBox(height: 8),
                  Text(
                    'App del técnico · SINSA',
                    style: textTheme.bodyLarge?.copyWith(
                      color: SinsaColors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    style: textTheme.bodyLarge?.copyWith(color: SinsaColors.navy),
                    decoration: const InputDecoration(
                      labelText: 'Correo',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    style: textTheme.bodyLarge?.copyWith(color: SinsaColors.navy),
                    decoration: const InputDecoration(
                      labelText: 'Contraseña',
                    ),
                    onSubmitted: (_) => _entrar(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFFB71C1C),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _cargando ? null : _entrar,
                    child: Text(_cargando ? 'Entrando…' : 'Entrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
