import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/catalog_view_model.dart';
import '../viewmodels/garage_view_model.dart';
import '../widgets/common.dart';
import '../widgets/states.dart';

/// S-16 Iskanje delov (US-08, US-05). Filters the cached catalog in memory (A6).
class PartSearchScreen extends StatefulWidget {
  const PartSearchScreen({super.key});

  @override
  State<PartSearchScreen> createState() => _PartSearchScreenState();
}

class _PartSearchScreenState extends State<PartSearchScreen> {
  final _query = TextEditingController();
  bool _onlyMine = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogViewModel>();
    final vehicle = context.watch<GarageViewModel>().selectedVehicle;
    final query = _query.text.trim();

    Widget results;
    if (catalog.loading) {
      results = const LoadingView();
    } else if (catalog.error != null) {
      results = ErrorView(message: catalog.error!, onRetry: () => catalog.load(force: true));
    } else {
      final offers = catalog.search(query, vehicle, onlyCompatible: _onlyMine && vehicle != null);
      results = offers.isEmpty
          ? MessageView(
              icon: Icons.search_off,
              message: query.isEmpty ? 'Katalog je prazen' : 'Ni zadetkov za »$query«',
            )
          : ListView.separated(
              itemCount: offers.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) => OfferTile(offers[i]),
            );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Deli'), actions: const [CartButton()]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _query,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Išči po imenu, oznaki ali kategoriji',
                border: const OutlineInputBorder(),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Počisti iskanje',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SwitchListTile(
            title: const Text('Samo za moje vozilo'),
            subtitle: Text(vehicle == null ? 'Ni izbranega vozila' : vehicle.label),
            value: _onlyMine && vehicle != null,
            onChanged: vehicle == null ? null : (v) => setState(() => _onlyMine = v),
          ),
          const Divider(height: 1),
          Expanded(child: results),
        ],
      ),
    );
  }
}
