import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const ToonApp());

class ToonApp extends StatelessWidget {
  const ToonApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const StudioPage(),
    );
  }
}

class LayerItem {
  LayerItem({required this.name, required this.bytes, this.isBg = false});
  final String name;
  final Uint8List bytes;
  final bool isBg;
  double x = 0, y = 0, scale = 1, blur = 0, bounce = 12, walk = 0;
  bool talk = false, greenKey = false;
}

class StudioPage extends StatefulWidget {
  const StudioPage({super.key});
  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final _picker = ImagePicker();
  final List<LayerItem> _layers = [];
  int _selected = 0;
  double _t = 0, _zoom = 1;
  bool _play = false;
  Timer? _timer;

  Future<void> _pick(String name, bool isBg) async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;
    final b = await x.readAsBytes();
    if (!mounted) return;
    setState(() {
      _layers.add(LayerItem(name: name, bytes: b, isBg: isBg));
      _selected = _layers.length - 1;
    });
  }

  void _toggle() {
    if (_play) {
      _timer?.cancel();
      setState(() => _play = false);
      return;
    }
    setState(() => _play = true);
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted) return;
      setState(() {
        _t += 0.033;
        for (final l in _layers) {
          if (!l.isBg && l.walk != 0) {
            l.x += l.walk * 0.033;
            if (l.x > 140) l.x = -140;
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cur = _layers.isEmpty ? null : _layers[_selected.clamp(0, _layers.length - 1)];
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Toon Studio'),
        actions: [
          IconButton(icon: Icon(_play ? Icons.pause : Icons.play_arrow), onPressed: _toggle),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              margin: const EdgeInsets.all(8),
              color: Colors.black,
              child: Transform.scale(
                scale: _zoom,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_layers.isEmpty)
                      const Center(child: Text('Add BG, Character, or Prop')),
                    for (final l in _layers) ...[
                      Builder(builder: (_) {
                        final b = (!l.isBg && _play) ? math.sin(_t * 7) * l.bounce : 0.0;
                        final talkScale = (l.talk && _play) ? 1.0 + math.sin(_t * 18).abs() * 0.08 : 1.0;
                        Widget w = Image.memory(l.bytes, fit: l.isBg ? BoxFit.cover : BoxFit.contain);
                        if (l.greenKey) {
                          w = Opacity(opacity: 0.85, child: w);
                        }
                        if (l.blur > 0) {
                          w = ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(sigmaX: l.blur, sigmaY: l.blur),
                            child: w,
                          );
                        }
                        return Transform.translate(
                          offset: Offset(l.x, l.y + b),
                          child: Transform.scale(scaleX: l.scale, scaleY: l.scale * talkScale, child: w),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 6,
            children: [
              ElevatedButton(onPressed: () => _pick('BG', true), child: const Text('+ BG')),
              ElevatedButton(onPressed: () => _pick('Char', false), child: const Text('+ Char')),
              ElevatedButton(onPressed: () => _pick('Prop', false), child: const Text('+ Bike/Car')),
            ],
          ),
          Expanded(
            flex: 3,
            child: cur == null
                ? const Center(child: Text('Pick a layer'))
                : ListView(
                    padding: const EdgeInsets.all(8),
                    children: [
                      Row(children: [
                        Text(cur.name),
                        const Spacer(),
                        FilterChip(label: const Text('Talk'), selected: cur.talk, onSelected: (v) => setState(() => cur.talk = v)),
                        const SizedBox(width: 6),
                        FilterChip(label: const Text('Key'), selected: cur.greenKey, onSelected: (v) => setState(() => cur.greenKey = v)),
                      ]),
                      Slider(value: cur.scale, min: 0.3, max: 2.5, onChanged: (v) => setState(() => cur.scale = v)),
                      Slider(value: cur.blur, min: 0, max: 12, onChanged: (v) => setState(() => cur.blur = v)),
                      Slider(value: cur.walk, min: 0, max: 90, onChanged: (v) => setState(() => cur.walk = v)),
                      Slider(value: _zoom, min: 0.7, max: 2.0, onChanged: (v) => setState(() => _zoom = v)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
