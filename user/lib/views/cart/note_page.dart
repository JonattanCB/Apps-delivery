import 'package:flutter/material.dart';

import '../widgets/app_widgets.dart';

class NotePage extends StatefulWidget {
  const NotePage({super.key, this.initial = ''});
  final String initial;
  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  late final text = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Instrucciones',
    nav: false,
    padding: true,
    child: Column(
      children: [
        AppField(
          text,
          'Escribe tus instrucciones',
          lines: 4,
          onChanged: (_) => setState(() {}),
        ),
        ActionButton(
          'Guardar',
          onPressed: text.text.isEmpty
              ? null
              : () => Navigator.pop(context, text.text),
        ),
      ],
    ),
  );
}
