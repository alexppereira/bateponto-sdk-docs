import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const BatePontoDemo());

class BatePontoDemo extends StatelessWidget {
  const BatePontoDemo({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BatePonto SDK — Flutter',
        theme: ThemeData(colorSchemeSeed: Colors.blue),
        home: const Inicio(),
      );
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  static const canal = MethodChannel('com.pontotel.bateponto/sdk');
  static const contexto = EventChannel('com.pontotel.bateponto/context');
  StreamSubscription<dynamic>? assinaturaContexto;
  bool abrindo = false;
  String? usuario;
  String? empresa;
  String? coletor;

  @override
  void initState() {
    super.initState();
    assinaturaContexto = contexto.receiveBroadcastStream().listen((event) {
      if (!mounted || event is! Map) return;
      setState(() {
        usuario = _identidade(event['user']);
        empresa = _identidade(event['company']);
        coletor = _identidade(event['collector']);
      });
    });
  }

  static String? _identidade(Object? valor) {
    if (valor is! Map) return null;
    final nome = valor['name'];
    final id = valor['id'];
    final nomeValido =
        nome is String && nome.trim().isNotEmpty ? nome.trim() : null;
    final idValido = id is String && id.trim().isNotEmpty ? id.trim() : null;
    if (nomeValido == null) return idValido == null ? null : 'ID: $idValido';
    return idValido == null ? nomeValido : '$nomeValido (ID: $idValido)';
  }

  @override
  void dispose() {
    assinaturaContexto?.cancel();
    super.dispose();
  }

  Future<void> abrir() async {
    setState(() => abrindo = true);
    try {
      await canal.invokeMethod<void>('open');
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o BatePonto.')),
        );
      }
    } finally {
      if (mounted) setState(() => abrindo = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Aplicativo Flutter')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Usuário: ${usuario ?? '—'}'),
              Text('Empresa: ${empresa ?? '—'}'),
              Text('Coletor: ${coletor ?? '—'}'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: abrindo ? null : abrir,
                child: Text(abrindo ? 'Abrindo…' : 'Abrir BatePonto'),
              ),
            ],
          ),
        ),
      );
}
