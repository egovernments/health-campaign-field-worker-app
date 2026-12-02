// Camera scanning in the browser: the rear camera in a <video> element,
// a frame every 300 ms decoded with the browser's BarcodeDetector where it
// exists (Chrome on Android) and with zxing_lib (pure Dart) elsewhere (Safari
// on iPhone has no BarcodeDetector). Each newly seen code is passed to
// [onDetected]; the scanner page then applies the same checks as on phones.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'package:zxing_lib/common.dart';
import 'package:zxing_lib/zxing.dart';

class WebScanView extends StatefulWidget {
  final String title;
  final void Function(String value) onDetected;
  final VoidCallback? onBackButtonPressed;

  const WebScanView({
    super.key,
    required this.title,
    required this.onDetected,
    this.onBackButtonPressed,
  });

  @override
  State<WebScanView> createState() => _WebScanViewState();
}

class _WebScanViewState extends State<WebScanView> {
  static int _nextId = 0;
  late final String _viewType = 'digit-web-scanner-${_nextId++}';
  final web.HTMLVideoElement _video = web.HTMLVideoElement();
  final web.HTMLCanvasElement _canvas = web.HTMLCanvasElement();
  web.MediaStream? _stream;
  Timer? _timer;
  bool _decoding = false;
  JSObject? _detector;
  final MultiFormatReader _reader = MultiFormatReader();
  String? _error;
  String? _lastValue;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _video
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover';
    ui_web.platformViewRegistry
        .registerViewFactory(_viewType, (int _) => _video);
    _detector = _createDetector();
    _start();
  }

  /// The browser's BarcodeDetector, if it has one.
  JSObject? _createDetector() {
    try {
      final ctor = web.window.getProperty<JSFunction?>('BarcodeDetector'.toJS);
      if (ctor == null) return null;
      return ctor.callAsConstructor<JSObject>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _start() async {
    try {
      final constraints = {
        'audio': false,
        'video': {
          'facingMode': {'ideal': 'environment'},
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        },
      }.jsify() as web.MediaStreamConstraints;
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;
      if (!mounted) {
        _stopTracks(stream);
        return;
      }
      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;
      _timer = Timer.periodic(
          const Duration(milliseconds: 300), (_) => _scanFrame());
    } catch (e) {
      if (mounted) {
        setState(() => _error =
            'Camera not available ($e). Allow camera access for this site, '
            'or enter the code manually.');
      }
    }
  }

  Future<void> _scanFrame() async {
    if (_decoding || _video.readyState < 2 || _video.videoWidth == 0) return;
    _decoding = true;
    try {
      // Decode a downscaled frame: fast enough on phones, sharp enough.
      final scale = _video.videoWidth > 960 ? 960 / _video.videoWidth : 1.0;
      final w = (_video.videoWidth * scale).round();
      final h = (_video.videoHeight * scale).round();
      _canvas
        ..width = w
        ..height = h;
      final ctx = _canvas.getContext('2d') as web.CanvasRenderingContext2D;
      ctx.drawImage(_video, 0, 0, w, h);
      final value = await (_detector != null
          ? _detectNative()
          : Future.value(_detectZxing(ctx, w, h)));
      if (value != null && value.isNotEmpty) _report(value);
    } catch (_) {
      // Nothing readable in this frame.
    } finally {
      _decoding = false;
    }
  }

  Future<String?> _detectNative() async {
    final promise =
        _detector!.callMethod<JSPromise<JSArray<JSObject>>>('detect'.toJS, _canvas);
    final codes = (await promise.toDart).toDart;
    if (codes.isEmpty) return null;
    return codes.first.getProperty<JSString?>('rawValue'.toJS)?.toDart;
  }

  String? _detectZxing(web.CanvasRenderingContext2D ctx, int w, int h) {
    final data = ctx.getImageData(0, 0, w, h).data.toDart;
    final pixels = Int32List(w * h);
    for (var i = 0, p = 0; i < pixels.length; i++, p += 4) {
      pixels[i] = (0xFF << 24) |
          (data[p] << 16) |
          (data[p + 1] << 8) |
          data[p + 2];
    }
    final bitmap =
        BinaryBitmap(HybridBinarizer(RGBLuminanceSource(w, h, pixels)));
    try {
      // QR, DataMatrix (GS1), PDF417, Aztec and 1D codes, as ML Kit reads.
      return _reader.decode(bitmap, const DecodeHint(tryHarder: true)).text;
    } on ReaderException {
      return null;
    }
  }

  /// A code once, and not again while it stays in view: only after it has
  /// been out of view for 1.5 s (moved away and back) is it read again.
  void _report(String value) {
    final now = DateTime.now();
    final stillInView = value == _lastValue &&
        now.difference(_lastAt) < const Duration(milliseconds: 1500);
    _lastValue = value;
    _lastAt = now;
    if (!stillInView) widget.onDetected(value);
  }

  void _stopTracks(web.MediaStream stream) {
    for (final t in stream.getTracks().toDart) {
      t.stop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    final s = _stream;
    if (s != null) _stopTracks(s);
    _video.srcObject = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        Positioned.fill(child: HtmlElementView(viewType: _viewType)),
        // Aim box, as on the phone scanner.
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        SafeArea(
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: widget.onBackButtonPressed ??
                    () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Text(widget.title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
        if (_error != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 120,
            child: Material(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
      ],
    );
  }
}
