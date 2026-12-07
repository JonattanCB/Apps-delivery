import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/navigation.dart';
import 'package:user_app_flutter/views/location/location_page.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class AddressSelectionPage extends StatelessWidget {
  const AddressSelectionPage({super.key, required this.addresses});
  final List<Json> addresses;
  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Seleccionar dirección de entrega',
    nav: false,
    footer: ActionButton(
      'Agregar nueva',
      onPressed: () async {
        final saved = await Navigator.push<bool>(
          context,
          animatedPageRoute(
            builder: (_) => const LocationPage(saveToAccount: true),
          ),
        );
        if (saved == true && context.mounted) Navigator.pop(context);
      },
    ),
    child: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (addresses.isEmpty)
          const EmptyState(
            'No tienes ninguna dirección de entrega guardada',
            icon: Icons.location_on_outlined,
          ),
        for (final address in addresses)
          Section(
            onTap: () => Navigator.pop(context, address),
            child: Row(
              children: [
                const Icon(Icons.radio_button_off, color: brandPrimary),
                const SizedBox(width: 14),
                Expanded(child: Text(string(address['address']))),
              ],
            ),
          ),
      ],
    ),
  );
}
