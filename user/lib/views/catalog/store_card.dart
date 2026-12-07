import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class StoreCard extends StatelessWidget {
  const StoreCard(
    this.store, {
    super.key,
    this.promo = false,
    this.category = false,
    this.requireOpen = false,
  });
  final Json store;
  final bool promo, category, requireOpen;
  @override
  Widget build(BuildContext context) => Section(
    padding: EdgeInsets.zero,
    onTap: () => openStore(context, store, requireOpen: requireOpen),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            AppImage(
              store['img'],
              height: 170,
              width: double.infinity,
              radius: 22,
            ),
            if (!truth(store['open']) && !promo)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'CERRADO',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              child: _pill(
                promo
                    ? string(store['discount'], 'DESTACADO')
                    : string(store['currency'], 'S/ '),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: _pill(
                string(store['dtime'], '25-35 min'),
                icon: Icons.schedule,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      string(store['name']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF006B2D),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _pill(
                    string(store['rating'], '0.0'),
                    icon: Icons.star_outline,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                string(store['address']),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              if (promo || category)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${store['currency'] ?? ''}${store['price'] ?? ''} ${category ? 'por persona' : 'aprox.'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: brandPrimary,
                          ),
                        ),
                      ),
                      Text(
                        category ? '${store['km'] ?? ''} km' : 'Ver menú',
                        style: const TextStyle(
                          color: brandPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _pill(String label, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 12), const SizedBox(width: 4)],
        Text(
          label,
          style: const TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
