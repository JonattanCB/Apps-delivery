import 'package:flutter/material.dart';

import '../../models/json.dart';
import 'ui.dart';

/// Compact rows shared only by the order list and delivery detail.
class OrderAmount extends StatelessWidget {
  const OrderAmount(this.label, this.value, {super.key, this.emphasis = false});
  final String label, value;
  final bool emphasis;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final labelWidget = Text(
          label,
          style: TextStyle(
            color: dark,
            fontSize: 14,
            fontWeight: emphasis ? FontWeight.w700 : FontWeight.w500,
          ),
        );
        final valueWidget = Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: primary,
            fontSize: emphasis ? 18 : 14,
            fontWeight: FontWeight.w700,
          ),
        );
        if ((constraints.maxWidth < 280 &&
                MediaQuery.textScalerOf(context).scale(14) > 19) ||
            value.length > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [labelWidget, const SizedBox(height: 4), valueWidget],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: labelWidget),
            const SizedBox(width: 12),
            Expanded(child: valueWidget),
          ],
        );
      },
    ),
  );
}

class OrderAddress extends StatelessWidget {
  const OrderAddress(
    this.label,
    this.address, {
    super.key,
    required this.icon,
    this.onTap,
  });
  final String label, address;
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: EdgeInsets.symmetric(vertical: onTap == null ? 6 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: dark,
                    ),
                  ),
                  TextSpan(text: present(address) ? address : '—'),
                ],
              ),
              style: const TextStyle(fontSize: 13, color: muted, height: 1.5),
            ),
          ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.chevron_right, size: 18, color: primary),
            ),
        ],
      ),
    );
    return onTap == null
        ? content
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: content,
            ),
          );
  }
}

class DeliveryContact extends StatelessWidget {
  const DeliveryContact({
    super.key,
    required this.title,
    required this.name,
    required this.address,
    required this.phone,
    this.onNavigate,
  });
  final String title, name, address, phone;
  final VoidCallback? onNavigate;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),
              ],
            ),
          ),
          if (present(phone)) ...[
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: title == 'Recojo'
                  ? 'Llamar a la tienda'
                  : 'Llamar al cliente',
              onPressed: () =>
                  openLink(context, Uri(scheme: 'tel', path: phone)),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(foregroundColor: primary),
              icon: const Icon(Icons.phone_outlined, size: 20),
            ),
          ],
        ],
      ),
      OrderAddress(
        'Dirección',
        address,
        icon: title == 'Recojo'
            ? Icons.store_outlined
            : Icons.location_on_outlined,
        onTap: onNavigate,
      ),
      if (present(phone))
        Text(phone, style: const TextStyle(color: muted, fontSize: 12)),
    ],
  );
}
