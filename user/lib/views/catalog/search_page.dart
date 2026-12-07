import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with PageActions {
  final query = TextEditingController();
  List<Json> catalog = [], trend = [];
  List<Json>? results;
  String searchQ = '';
  @override
  void initState() {
    super.initState();
    catalog = rows(app.storage.json('all_data'));
    trend = rows(app.storage.json('trend_data'));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => perform(() async {
        final data = object((await app.catalog.homepage())['data']);
        catalog = rows(data['search_data']);
        trend = rows(data['trend']);
        await app.storage.setJson('all_data', catalog);
        await app.storage.setJson('trend_data', trend);
      }),
    );
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void changed(String value) {
    setState(() {
      results = null;
      searchQ = '';
    });
    if (value.trim().length < 3) return;
    final history = values(app.storage.json('search_query'))
        .map((v) => string(v))
        .toList();
    if (!history.contains(value)) {
      history.add(value);
      app.storage.setJson('search_query', history);
    }
  }

  Future<void> select(Json row) async {
    if (!truth(row['item'])) {
      await openStore(context, row);
      return;
    }
    await perform(() async {
      results = rows((await app.catalog.getSearch(row['id']))['data']);
      searchQ = string(row['name']);
    });
  }

  @override
  Widget build(BuildContext context) {
    final term = query.text.trim().toLowerCase();
    final filtered =
        results ??
        (term.isEmpty
            ? trend
            : term.length < 3
            ? <Json>[]
            : catalog
                  .where(
                    (row) => [
                      row['name'],
                      row['address'],
                      row['category'] ?? row['cate_name'],
                    ].any((v) => string(v).toLowerCase().contains(term)),
                  )
                  .toList());
    return AppPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 18, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => back(context),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: TextField(
                    controller: query,
                    autofocus: true,
                    onChanged: changed,
                    decoration: InputDecoration(
                      hintText: 'Buscar restaurante o platillo',
                      suffixIcon: query.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.cancel),
                              onPressed: () {
                                query.clear();
                                changed('');
                              },
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (results != null)
                  Heading('Tiendas para "$searchQ"')
                else if (term.isEmpty && trend.isNotEmpty)
                  const Heading('Tendencias de búsqueda')
                else if (filtered.isNotEmpty)
                  Heading('Resultados para "${query.text}"'),
                for (final row in filtered)
                  Section(
                    padding: const EdgeInsets.all(10),
                    onTap: () => results != null
                        ? openStore(context, row, requireOpen: true)
                        : term.isEmpty
                        ? openStore(context, row)
                        : select(row),
                    child: Row(
                      children: [
                        AppImage(
                          row['img'],
                          width: 65,
                          height: 65,
                          radius: 15,
                          fallback: truth(row['item'])
                              ? 'upload/product/default.jpeg'
                              : 'upload/default/storedefault.png',
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                string(row['name']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (present(row['store_name'] ?? row['address']))
                                Text(
                                  string(row['store_name'] ?? row['address']),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: muted,
                                  ),
                                ),
                              if (number(row['rating']) > 0)
                                Text(
                                  '★ ${row['rating']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: brandPrimary,
                                  ),
                                ),
                              if (results != null && !truth(row['open']))
                                const Text(
                                  'Cerrado en este momento',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.red,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: muted),
                      ],
                    ),
                  ),
                if (!busy && term.length >= 3 && filtered.isEmpty)
                  const EmptyState(
                    'No encontramos resultados para esta búsqueda',
                    icon: Icons.search,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
