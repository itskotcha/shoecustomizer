import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../models/custom_design.dart';
import '../models/shoe_parts.dart';

/// State กลางของแอป ใช้เก็บสถานะการออกแบบรองเท้า
/// - รุ่นที่กำลังออกแบบอยู่ (selectedModelId)
/// - ชิ้นส่วนที่กำลังถูกเลือกอยู่บนหน้าจอ (selectedPartId) — อ้างอิงจาก shoeParts
/// - สีของแต่ละชิ้นส่วน (partColors: partId -> Color)
///
/// ใช้ ChangeNotifier + provider package เพื่อให้หน้า Customizer
/// และหน้า Summary อ่าน/แก้ไขค่าเดียวกันได้ และ UI rebuild อัตโนมัติ
class CustomizerState extends ChangeNotifier {
  String? selectedModelId;

  String selectedPartId = shoeParts.first.id;

  // key = partId, value = สีปัจจุบัน — เริ่มต้นทุกชิ้นเป็นสีขาว
  final Map<String, Color> partColors = {
    for (final part in shoeParts) part.id: Colors.white,
  };

  final List<ShoeSticker> stickers = [];
  final List<DrawingStroke> drawingStrokes = [];

  Color brushColor = Colors.black;
  double brushSize = 7;
  BrushType brushType = BrushType.round;

  void setModel(String modelId) {
    selectedModelId = modelId;
    notifyListeners();
  }

  void selectPart(String partId) {
    selectedPartId = partId;
    notifyListeners();
  }

  void selectColorForCurrentPart(Color color) {
    partColors[selectedPartId] = color;
    notifyListeners();
  }

  Color colorOf(String partId) => partColors[partId] ?? Colors.white;

  void addSticker({
    required String id,
    required Uint8List imageBytes,
    required String surface,
  }) {
    if (stickers.any((sticker) => sticker.id == id)) return;
    stickers.add(
      ShoeSticker(
        id: id,
        imageBytes: imageBytes,
        surface: surface,
      ),
    );
    notifyListeners();
  }

  void updateSticker(
    String id, {
    String? surface,
    double? scale,
    double? rotation,
  }) {
    final index = stickers.indexWhere((sticker) => sticker.id == id);
    if (index == -1) return;
    stickers[index] = stickers[index].copyWith(
      surface: surface,
      scale: scale,
      rotation: rotation,
    );
    notifyListeners();
  }

  void removeSticker(String id) {
    stickers.removeWhere((sticker) => sticker.id == id);
    notifyListeners();
  }

  void setBrushColor(Color color) {
    brushColor = color;
    notifyListeners();
  }

  void setBrushSize(double size) {
    brushSize = size;
    notifyListeners();
  }

  void setBrushType(BrushType type) {
    brushType = type;
    notifyListeners();
  }

  void startSurfaceStroke(String strokeId, String surface) {
    if (drawingStrokes.any((stroke) => stroke.id == strokeId)) return;
    drawingStrokes.add(
      DrawingStroke(
        id: strokeId,
        surfacePoints: [surface],
        color: brushColor,
        width: brushSize,
        brushType: brushType,
      ),
    );
    notifyListeners();
  }

  void appendSurfaceStrokePoint(String strokeId, String surface) {
    final index = drawingStrokes.indexWhere((stroke) => stroke.id == strokeId);
    if (index == -1) return;
    drawingStrokes[index].surfacePoints.add(surface);
  }

  String? undoLastStroke() {
    if (drawingStrokes.isEmpty) return null;
    final id = drawingStrokes.removeLast().id;
    notifyListeners();
    return id;
  }

  void clearDrawing() {
    drawingStrokes.clear();
    notifyListeners();
  }

  bool get hasDecorations => stickers.isNotEmpty || drawingStrokes.isNotEmpty;

  // รีเซ็ตค่าทั้งหมด (ใช้ตอนกลับไปเริ่มออเดอร์ใหม่หลังชำระเงินสำเร็จ)
  void resetDesign() {
    for (final part in shoeParts) {
      partColors[part.id] = Colors.white;
    }
    selectedPartId = shoeParts.first.id;
    selectedModelId = null;
    stickers.clear();
    drawingStrokes.clear();
    brushColor = Colors.black;
    brushSize = 7;
    brushType = BrushType.round;
    notifyListeners();
  }
}
