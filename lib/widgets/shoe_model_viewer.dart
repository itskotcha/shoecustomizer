import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:webview_flutter/webview_flutter.dart'
    show JavascriptChannel, WebViewController;

import '../models/custom_design.dart';
import '../models/shoe_parts.dart';

typedef StickerSurfaceCallback = void Function(String id, String surface);
typedef StrokeSurfaceCallback = void Function(String strokeId, String surface);

/// แสดงรองเท้า 3D และวาดสติกเกอร์/ลายเส้นลง texture ผ่านพิกัด UV ของ mesh
class ShoeModelViewer extends StatefulWidget {
  final String assetPath;
  final List<ShoePart3D> parts;
  final Map<String, Color> initialColors;
  final bool autoRotate;
  final bool cameraControls;
  final bool decorationEditable;
  final CustomizerTool tool;
  final Color brushColor;
  final double brushSize;
  final BrushType brushType;
  final List<ShoeSticker> stickers;
  final List<DrawingStroke> drawingStrokes;
  final String? selectedStickerId;
  final StickerSurfaceCallback? onStickerPlaced;
  final StickerSurfaceCallback? onStickerMoved;
  final ValueChanged<String?>? onStickerSelected;
  final StrokeSurfaceCallback? onStrokeStarted;
  final StrokeSurfaceCallback? onStrokePointAdded;

  const ShoeModelViewer({
    super.key,
    required this.assetPath,
    required this.parts,
    required this.initialColors,
    this.autoRotate = false,
    this.cameraControls = true,
    this.decorationEditable = false,
    this.tool = CustomizerTool.color,
    this.brushColor = Colors.black,
    this.brushSize = 7,
    this.brushType = BrushType.round,
    this.stickers = const [],
    this.drawingStrokes = const [],
    this.selectedStickerId,
    this.onStickerPlaced,
    this.onStickerMoved,
    this.onStickerSelected,
    this.onStrokeStarted,
    this.onStrokePointAdded,
  });

  @override
  State<ShoeModelViewer> createState() => ShoeModelViewerState();
}

class ShoeModelViewerState extends State<ShoeModelViewer> {
  String? _painterScript;
  String? _assetError;
  WebViewController? _controller;
  Timer? _colorTimer;
  bool _sendingColors = false;
  final Map<String, Color> _pendingColors = {};
  late Map<String, Color> _colors;
  late CustomizerTool _tool;
  late Color _brushColor;
  late double _brushSize;
  late BrushType _brushType;
  Map<String, Object?>? _pendingSticker;

  @override
  void initState() {
    super.initState();
    _colors = Map.of(widget.initialColors);
    _tool = widget.tool;
    _brushColor = widget.brushColor;
    _brushSize = widget.brushSize;
    _brushType = widget.brushType;
    unawaited(_loadPainterAssets());
  }

  Future<void> _loadPainterAssets() async {
    try {
      final engine = await rootBundle.loadString('assets/shoe_painter_v3_2.js');
      final decoder = await rootBundle.loadString('assets/draco/draco_decoder.js');
      final decoderUrl = 'data:application/javascript;base64,${base64Encode(utf8.encode(decoder))}';
      final script = engine + '\nwindow.__shoeDecoderUrl = ' +
          jsonEncode(decoderUrl) + ';\n' + _texturePainterLoaderJavaScript;
      if (mounted) setState(() => _painterScript = script);
    } catch (error) {
      if (mounted) setState(() => _assetError = 'โหลดไฟล์เครื่องมือไม่สำเร็จ: $error');
    }
  }

  @override
  void didUpdateWidget(covariant ShoeModelViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tool = widget.tool;
    _brushColor = widget.brushColor;
    _brushSize = widget.brushSize;
    _brushType = widget.brushType;
    if (_controller != null) {
      _syncEditorConfig();
      selectSticker(widget.selectedStickerId);
    }
  }

  Future<void> applyColor(String partId, Color color) async {
    _colors[partId] = color;
    _pendingColors[partId] = color;
    _scheduleColors();
  }

  void _scheduleColors() {
    if (!mounted || _controller == null || _sendingColors ||
        _colorTimer != null || _pendingColors.isEmpty) return;
    _colorTimer = Timer(const Duration(milliseconds: 33), () {
      _colorTimer = null;
      unawaited(_flushColors());
    });
  }

  Future<void> _flushColors() async {
    if (!mounted || _sendingColors) return;
    _sendingColors = true;
    final batch = Map<String, Color>.of(_pendingColors);
    _pendingColors.clear();
    try {
      for (final entry in batch.entries) {
        if (!mounted) break;
        await _applySinglePartColor(entry.key, entry.value);
      }
    } finally {
      _sendingColors = false;
      _scheduleColors();
    }
  }

  @override
  void dispose() {
    _colorTimer?.cancel();
    _pendingColors.clear();
    super.dispose();
  }

  Future<void> setEditorTool(CustomizerTool tool) async {
    _tool = tool;
    await _syncEditorConfig();
  }

  Future<void> setBrush({Color? color, double? size, BrushType? type}) async {
    if (color != null) _brushColor = color;
    if (size != null) _brushSize = size;
    if (type != null) _brushType = type;
    await _syncEditorConfig();
  }

  /// เตรียมรูปไว้ แล้วให้ผู้ใช้แตะผิวรองเท้าเพื่อวางตำแหน่งจริง
  Future<void> prepareSticker(String id, Uint8List bytes) async {
    _pendingSticker = {
      'id': id,
      'src': _dataUrl(bytes),
      'scale': 1.0,
      'rotation': 0.0,
    };
    await _runEditor('setPendingSticker', _pendingSticker);
  }

  Future<void> cancelPendingSticker() async {
    _pendingSticker = null;
    await _runEditor('setPendingSticker', null);
  }

  Future<void> selectSticker(String? id) async {
    await _runEditor('selectSticker', id);
  }

  Future<void> updateStickerTransform(ShoeSticker sticker) async {
    await _runEditor('updateSticker', {
      'id': sticker.id,
      'surface': sticker.surface,
      'scale': sticker.scale,
      'rotation': sticker.rotation,
    });
  }

  Future<void> removeSticker(String id) async {
    await _runEditor('removeSticker', id);
  }

  Future<void> removeStroke(String id) async {
    await _runEditor('removeStroke', id);
  }

  Future<void> clearDrawing() async {
    await _runEditor('clearDrawing', null);
  }

  Future<void> _syncEditorConfig() async {
    await _runEditor('setConfig', {
      'tool': widget.decorationEditable ? _tool.name : 'color',
      'color': _colorHex(_brushColor),
      'size': _brushSize,
      'brush': _brushType.name,
      'editable': widget.decorationEditable,
    });
  }

  Future<void> _runEditor(String method, Object? argument) async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.runJavaScript(
        "if (window.callShoePainter) { window.callShoePainter('$method', [${jsonEncode(argument)}]); } "
        "else if (window.shoePainter && window.shoePainter.$method) { window.shoePainter.$method(${jsonEncode(argument)}); }",
      );
    } catch (_) {
      // WebView อาจกำลังเปลี่ยนหน้า/ปิดตัวอยู่
    }
  }

  /// ส่ง state ปัจจุบันซ้ำเมื่อ JavaScript bridge พร้อม โดยไม่ต้องรอ ModelLoaded
  Future<void> _primePainterBridge(WebViewController controller) async {
    for (var attempt = 0; attempt < 120; attempt++) {
      if (!mounted || _controller != controller) return;
      try {
        final result = await controller.runJavaScriptReturningResult(
          'Boolean(window.callShoePainter)',
        );
        if (result == true || result.toString() == 'true') {
          await _applyAllColors();
          await _renderStoredDecorations();
          await _syncEditorConfig();
          await selectSticker(widget.selectedStickerId);
          if (_pendingSticker != null) {
            await _runEditor('setPendingSticker', _pendingSticker);
          }
          return;
        }
      } catch (_) {
        // หน้า HTML อาจยังเริ่มทำงานไม่ครบ รอแล้วลองใหม่
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> _applyAllColors() async {
    for (final entry in _colors.entries) {
      await _applySinglePartColor(entry.key, entry.value);
    }
  }

  Future<void> _applySinglePartColor(String partId, Color color) async {
    final part = findShoePart(widget.parts, partId);
    final controller = _controller;
    if (part == null || controller == null) return;
    final r = (color.red / 255.0).toStringAsFixed(4);
    final g = (color.green / 255.0).toStringAsFixed(4);
    final b = (color.blue / 255.0).toStringAsFixed(4);
    final indicesJs = part.materialIndices.join(',');
    final js = '''
      (function() {
        var indices = [$indicesJs];
        if (window.callShoePainter) {
          window.callShoePainter('setMaterialColor', [indices, [$r, $g, $b]]);
          return;
        }
        if (window.shoePainter) {
          window.shoePainter.setMaterialColor(indices, [$r, $g, $b]);
          return;
        }
        var mv = document.querySelector('model-viewer');
        if (!mv || !mv.model) return;
        indices.forEach(function(i) {
          var mat = mv.model.materials[i];
          if (mat && mat.pbrMetallicRoughness) {
            mat.pbrMetallicRoughness.setBaseColorFactor([$r, $g, $b, 1.0]);
          }
        });
      })();
    ''';
    try {
      await controller.runJavaScript(js);
    } catch (_) {
      // เพิกเฉยหาก WebView ยังไม่พร้อม 100%
    }
  }

  Future<void> _renderStoredDecorations() async {
    final payload = {
      'stickers': widget.stickers.map(_stickerPayload).toList(growable: false),
      'strokes': widget.drawingStrokes.map((stroke) => {
            'id': stroke.id,
            'surfaces': stroke.surfacePoints,
            'color': _colorHex(stroke.color),
            'size': stroke.width,
            'brush': stroke.brushType.name,
          }).toList(growable: false),
    };
    await _runEditor('renderAll', payload);
  }

  Map<String, Object?> _stickerPayload(ShoeSticker sticker) => {
        'id': sticker.id,
        'src': _dataUrl(sticker.imageBytes),
        'surface': sticker.surface,
        'scale': sticker.scale,
        'rotation': sticker.rotation,
      };

  String _dataUrl(Uint8List bytes) {
    var mime = 'image/png';
    if (bytes.length >= 3 && bytes[0] == 0xff && bytes[1] == 0xd8) {
      mime = 'image/jpeg';
    } else if (bytes.length >= 12 &&
        bytes[0] == 0x52 && bytes[1] == 0x49 &&
        bytes[2] == 0x46 && bytes[3] == 0x46) {
      mime = 'image/webp';
    }
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  String _colorHex(Color color) =>
      '#${color.value.toRadixString(16).padLeft(8, '0').substring(2)}';

  void _handleDesignMessage(String rawMessage) {
    try {
      final event = jsonDecode(rawMessage) as Map<String, dynamic>;
      final type = event['type'] as String?;
      final id = event['id'] as String?;
      final surface = event['surface'] as String?;
      switch (type) {
        case 'stickerPlaced':
          if (id != null && surface != null) {
            _pendingSticker = null;
            widget.onStickerPlaced?.call(id, surface);
          }
          break;
        case 'stickerMoved':
          if (id != null && surface != null) widget.onStickerMoved?.call(id, surface);
          break;
        case 'stickerSelected':
          widget.onStickerSelected?.call(id);
          break;
        case 'strokeStarted':
          if (id != null && surface != null) widget.onStrokeStarted?.call(id, surface);
          break;
        case 'strokePoint':
          if (id != null && surface != null) widget.onStrokePointAdded?.call(id, surface);
          break;
      }
    } catch (_) {
      // ข้ามข้อความที่ไม่ใช่ event ของ editor
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_assetError != null) return Center(child: Text(_assetError!));
    if (_painterScript == null) return const Center(child: CircularProgressIndicator());
    return ModelViewer(
      key: ValueKey(widget.assetPath),
      backgroundColor: Colors.transparent,
      src: widget.assetPath,
      alt: 'โมเดล 3D รองเท้าที่กำลังออกแบบ',
      autoRotate: widget.autoRotate,
      autoRotateDelay: 0,
      rotationPerSecond: '18deg',
      cameraControls: widget.cameraControls,
      disableZoom: false,
      ar: false,
      onWebViewCreated: (controller) {
        _controller = controller;
        _scheduleColors();
        unawaited(_primePainterBridge(controller));
      },
      relatedJs: _painterScript!,
      javascriptChannels: {
        JavascriptChannel('ModelLoaded', onMessageReceived: (_) async {
          await _applyAllColors();
          await _renderStoredDecorations();
          await _syncEditorConfig();
          await selectSticker(widget.selectedStickerId);
          if (_pendingSticker != null) await _runEditor('setPendingSticker', _pendingSticker);
        }),
        JavascriptChannel('DesignEvent', onMessageReceived: (message) {
          _handleDesignMessage(message.message);
        }),
      },
    );
  }
}

const String _texturePainterLoaderJavaScript = r'''
  (function() {
    if (!window.__shoePainterQueue) window.__shoePainterQueue = [];
    if (!window.callShoePainter) {
      window.callShoePainter = function(method, args) {
        const painter = window.shoePainter;
        if (painter && typeof painter[method] === 'function') {
          return painter[method].apply(painter, args || []);
        }
        window.__shoePainterQueue.push({ method: method, args: args || [] });
      };
    }
    if (window.shoePainter || window.__shoePainterLoading) return;
    const mv = document.querySelector('model-viewer');
    if (!mv) return;
    window.__shoePainterLoading = true;

    const modelUrl = mv.src || mv.getAttribute('src');
    try {
      window.startShoePainter({
        modelUrl: modelUrl,
        dracoDecoderUrl: window.__shoeDecoderUrl
      });
      const queued = window.__shoePainterQueue.splice(0);
      queued.forEach(function(call) {
        window.callShoePainter(call.method, call.args);
      });
    } catch (error) {
      window.__shoePainterLoading = false;
      const message = document.createElement('div');
      message.textContent = 'เปิดเครื่องมือตกแต่งไม่สำเร็จ: ' + error.message;
      message.style.cssText = 'position:fixed;inset:0;background:white;color:red;z-index:999;padding:16px';
      document.body.appendChild(message);
      console.error(error);
    }
  })();
''';
