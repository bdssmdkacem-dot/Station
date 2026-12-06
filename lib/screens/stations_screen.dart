import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/station.dart';
import '../state/app_state.dart';
import '../widgets/fuel_selector.dart';
import '../widgets/helpers.dart';
import '../widgets/station_tile.dart';

enum _Sort { price, distance, saving }

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  bool _showMap = false;
  _Sort _sort = _Sort.price;

  List<StationPrice> _sorted(AppState st) {
    final list = [...st.stations];
    int byDistance(StationPrice a, StationPrice b) =>
        a.distanceM.compareTo(b.distanceM);
    switch (_sort) {
      case _Sort.distance:
        list.sort(byDistance);
        break;
      case _Sort.price:
        list.sort((a, b) {
          // الأسعار الصالحة أولاً، ثم القديمة، ثم بلا سعر
          int rank(StationPrice s) => s.isUsable ? 0 : (s.price != null ? 1 : 2);
          final r = rank(a).compareTo(rank(b));
          if (r != 0) return r;
          if (a.price != null && b.price != null) {
            final p = a.price!.compareTo(b.price!);
            if (p != 0) return p;
          }
          return byDistance(a, b);
        });
        break;
      case _Sort.saving:
        list.sort((a, b) {
          final sa = a.isUsable ? (st.savingFor(a) ?? -1e9) : -1e9;
          final sb = b.isUsable ? (st.savingFor(b) ?? -1e9) : -1e9;
          final c = sb.compareTo(sa);
          return c != 0 ? c : byDistance(a, b);
        });
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final list = _sorted(st);
        return Scaffold(
          appBar: AppBar(
            title: const Text('المحطات'),
            actions: [
              IconButton(
                tooltip: _showMap ? 'عرض القائمة' : 'عرض الخريطة',
                icon: Icon(_showMap ? Icons.list : Icons.map),
                onPressed: () => setState(() => _showMap = !_showMap),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FuelSelector(value: st.fuel, onChanged: st.setFuel),
                    SegmentedButton<_Sort>(
                      segments: const [
                        ButtonSegment(value: _Sort.price, label: Text('السعر')),
                        ButtonSegment(
                            value: _Sort.distance, label: Text('المسافة')),
                        ButtonSegment(
                            value: _Sort.saving, label: Text('التوفير')),
                      ],
                      selected: {_sort},
                      onSelectionChanged: (s) =>
                          setState(() => _sort = s.first),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _showMap ? _MapView(state: st, stations: list) : _ListView(state: st, stations: list),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ListView extends StatelessWidget {
  const _ListView({required this.state, required this.stations});
  final AppState state;
  final List<StationPrice> stations;

  @override
  Widget build(BuildContext context) {
    if (stations.isEmpty) {
      return Center(
        child: Text(state.loading ? 'جارٍ التحميل…' : 'لا توجد محطات في النطاق'),
      );
    }
    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: stations.length,
        itemBuilder: (_, i) => StationTile(
          station: stations[i],
          saving: stations[i].isUsable ? state.savingFor(stations[i]) : null,
        ),
      ),
    );
  }
}

class _MapView extends StatelessWidget {
  const _MapView({required this.state, required this.stations});
  final AppState state;
  final List<StationPrice> stations;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FlutterMap(
      options: MapOptions(
        initialCenter: LatLng(state.lat, state.lng),
        initialZoom: 12.5,
      ),
      children: [
        // ملاحظة: خادم OSM العام للاختبار فقط. للإنتاج استعمل مزود بلاطات بترخيص مناسب.
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'ma.stationplus.station_plus',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: LatLng(state.lat, state.lng),
              width: 24,
              height: 24,
              child: Icon(Icons.my_location, color: cs.primary),
            ),
            for (final s in stations)
              Marker(
                point: LatLng(s.lat, s.lng),
                width: 76,
                height: 44,
                child: GestureDetector(
                  onTap: () => _showSheet(context, s),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.isUsable ? cs.primary : cs.outline,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      s.price == null ? '—' : s.price!.toStringAsFixed(2),
                      style: TextStyle(
                          color: cs.onPrimary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const RichAttributionWidget(
          attributions: [TextSourceAttribution('© مساهمو OpenStreetMap')],
        ),
      ],
    );
  }

  void _showSheet(BuildContext context, StationPrice s) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: StationTile(
          station: s,
          saving: s.isUsable ? state.savingFor(s) : null,
        ),
      ),
    );
  }
}