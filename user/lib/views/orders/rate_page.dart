import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/app_widgets.dart';

class RatePage extends StatefulWidget {
  const RatePage({super.key, required this.id});
  final String id;
  @override
  State<RatePage> createState() => _RatePageState();
}

class _RatePageState extends State<RatePage> with PageActions {
  int stars = 0;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> submit() => perform(() async {
    if (stars == 0) {
      toast(context, 'Por favor selecciona una calificación para continuar.');
      return;
    }
    await app.orders.rating({
      'comment': comment.text,
      'user_id': app.storage.get('user_id'),
      'star': stars,
      'oid': widget.id,
    });
    if (mounted) {
      toast(context, '¡Gracias! Calificación enviada correctamente.');
      back(context, '/my');
    }
  });
  @override
  Widget build(BuildContext context) => AppPage(
    title: app.label('rating_title', 'Calificar pedido'),
    brandHeader: true,
    padding: true,
    child: ListView(
      children: [
        Text(
          app.label('rating_des', 'Comparte tu experiencia con este pedido.'),
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                onPressed: () => setState(() => stars = i),
                icon: Icon(
                  stars >= i ? Icons.star : Icons.star_border,
                  color: Colors.deepOrange,
                  size: 30,
                ),
              ),
          ],
        ),
        const SizedBox(height: 25),
        AppField(comment, 'Escribe tu opinión', lines: 4),
        ActionButton(
          app.label('submit_btn', 'Enviar'),
          onPressed: submit,
          busy: busy,
        ),
      ],
    ),
  );
}
