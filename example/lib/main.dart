import 'package:china_geo_lib/china_geo_lib.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _lib = ChinaGeoLib();
  final _lngController = TextEditingController(text: '116.4074');
  final _latController = TextEditingController(text: '39.9042');

  String _result = '输入经纬度后点击查询';

  @override
  void dispose() {
    _lngController.dispose();
    _latController.dispose();
    super.dispose();
  }

  Future<void> _query() async {
    final lng = double.tryParse(_lngController.text.trim());
    final lat = double.tryParse(_latController.text.trim());
    if (lng == null || lat == null) {
      setState(() => _result = '经纬度格式错误');
      return;
    }

    final geo = await _lib.resolveGeoAdmin(lng, lat);
    setState(() {
      _result =
          '省: ${geo.province}\n市: ${geo.city}\n区: ${geo.district}\n'
          'code: ${geo.provinceCode}/${geo.cityCode}/${geo.districtCode}\n'
          'center: ${geo.centerLng}, ${geo.centerLat}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('china_geo_lib 测试')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lngController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '经度 lng',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _latController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '纬度 lat',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _query, child: const Text('查询')),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _result,
                  style: const TextStyle(fontSize: 16, height: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
