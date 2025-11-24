import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../domain/entities/site.dart';

class SiteFormPage extends StatefulWidget {
  final Site? initial;
  const SiteFormPage({super.key, this.initial});

  @override
  State<SiteFormPage> createState() => _SiteFormPageState();
}

class _SiteFormPageState extends State<SiteFormPage> {
  final _name = TextEditingController();
  final _lat  = TextEditingController();
  final _lng  = TextEditingController();
  double _radius = 150;

  LatLng? _marker;
  GoogleMapController? _map;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      final s = widget.initial!;
      _name.text = s.name;
      _lat.text  = s.lat.toStringAsFixed(6);
      _lng.text  = s.lng.toStringAsFixed(6);
      _radius = s.radiusMeters;
      _marker = LatLng(s.lat, s.lng);
    }
  }

  LatLng _initialCamera() {
    if (_marker != null) return _marker!;
    // موقع افتراضي بسيط
    return const LatLng(33.5100, 36.2800);
  }

  void _onMapTap(LatLng pos) {
    setState(() {
      _marker = pos;
      _lat.text = pos.latitude.toStringAsFixed(6);
      _lng.text = pos.longitude.toStringAsFixed(6);
    });
  }

  void _save() {
    final name = _name.text.trim();
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (name.isEmpty || lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل اسمًا وإحداثيات صحيحة.')));
      return;
    }
    final id = widget.initial?.id ?? 'site-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(9999)}';
    final s = Site(id: id, name: name, lat: lat, lng: lng, radiusMeters: _radius);
    Navigator.pop(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>{};
    final circles = <Circle>{};
    if (_marker != null) {
      markers.add(Marker(markerId: const MarkerId('m'), position: _marker!));
      circles.add(Circle(
        circleId: const CircleId('c'),
        center: _marker!,
        radius: _radius,
        strokeWidth: 2,
        fillColor: const Color(0x2200AA88),
        strokeColor: const Color(0xFF00AA88),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.initial == null ? 'إضافة موقع' : 'تعديل موقع')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'اسم الموقع')),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: TextField(controller: _lat, decoration: const InputDecoration(labelText: 'Latitude'), keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _lng, decoration: const InputDecoration(labelText: 'Longitude'), keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('نصف القطر:'),
              Expanded(
                child: Slider(
                  min: 50, max: 300, divisions: 10,
                  value: _radius,
                  label: '${_radius.toInt()}م',
                  onChanged: (v) => setState(() => _radius = v),
                ),
              ),
              Text('${_radius.toInt()}م'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 300,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: _initialCamera(), zoom: 14),
              onMapCreated: (c) => _map = c,
              onTap: _onMapTap,
              markers: markers,
              circles: circles,
              myLocationButtonEnabled: false,
              myLocationEnabled: false,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text('حفظ')),
        ],
      ),
    );
  }
}
