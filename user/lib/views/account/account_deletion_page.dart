import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../widgets/app_widgets.dart';

class AccountDeletionPage extends StatefulWidget {
  const AccountDeletionPage({super.key});
  @override
  State<AccountDeletionPage> createState() => _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<AccountDeletionPage> {
  final password = TextEditingController();
  bool confirmed = false, busy = false;
  String? error;
  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !confirmed || password.text.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    final app = AppScope.read(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      final result = await app.requestAccountDeletion(password.text);
      if (mounted) password.clear();
      if (!navigator.mounted) return;
      await showDialog<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(
            result['status'] == 'completed'
                ? 'Cuenta eliminada'
                : 'Solicitud registrada',
          ),
          content: SingleChildScrollView(
            child: Text(
              '${result['message']}\n\nReferencia: ${result['reference']}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      if (navigator.mounted) {
        navigator.pushNamedAndRemoveUntil('/login', (_) => false);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Eliminar mi cuenta',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Tu cuenta y tus datos',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        const Text(
          'Se eliminarán tu perfil, contacto, direcciones, ubicación guardada, fotos y documentos asociados. Las credenciales y sesiones dejarán de funcionar. La eliminación es permanente.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Los pedidos y movimientos conservan importes y trazabilidad sin tu antiguo perfil. Si tienes pedidos en curso, registraremos la solicitud y se completará al terminarlos. Puedes pedir seguimiento en Ayuda y soporte.',
        ),
        const SizedBox(height: 24),
        TextField(
          controller: password,
          obscureText: true,
          enabled: !busy,
          autofillHints: const [AutofillHints.password],
          maxLength: 128,
          decoration: const InputDecoration(
            labelText: 'Contraseña actual',
            border: OutlineInputBorder(),
          ),
        ),
        CheckboxListTile(
          value: confirmed,
          contentPadding: EdgeInsets.zero,
          onChanged: busy
              ? null
              : (value) => setState(() => confirmed = value ?? false),
          title: const Text(
            'Solicito eliminar mi cuenta y sus datos asociados.',
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(error!, style: const TextStyle(color: Colors.red)),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy || !confirmed ? null : submit,
          icon: const Icon(Icons.delete_forever_outlined),
          label: Text(busy ? 'Procesando…' : 'Solicitar eliminación'),
        ),
      ],
    ),
  );
}
