import 'dart:typed_data';

import 'package:flutter/material.dart';

/// โหมดเครื่องมือในหน้าตกแต่งรองเท้า
enum CustomizerTool { color, sticker, draw }

/// รูปแบบหัวปากกาที่รองรับ
enum BrushType { round, marker, highlighter, spray }

/// รูปภาพที่ผู้ใช้นำเข้ามาเป็นสติกเกอร์
class ShoeSticker {
  final String id;
  final Uint8List imageBytes;
  /// ตำแหน่ง UV และ material บนผิว mesh เช่น uv|3|0.42|0.67
  /// ค่านี้ผูกกับ texture ของโมเดล ไม่ใช่พิกัด 2D บนหน้าจอ
  final String surface;
  final double scale;
  final double rotation;

  const ShoeSticker({
    required this.id,
    required this.imageBytes,
    required this.surface,
    this.scale = 1,
    this.rotation = 0,
  });

  ShoeSticker copyWith({
    String? id,
    Uint8List? imageBytes,
    String? surface,
    double? scale,
    double? rotation,
  }) {
    return ShoeSticker(
      id: id ?? this.id,
      imageBytes: imageBytes ?? this.imageBytes,
      surface: surface ?? this.surface,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
    );
  }
}

/// เส้นหนึ่งเส้นที่วาดบนผิวรองเท้า 3D
/// แต่ละจุดเป็นตำแหน่ง UV บน material จึงแนบและหมุนตามผิว mesh จริง
class DrawingStroke {
  final String id;
  final List<String> surfacePoints;
  final Color color;
  final double width;
  final BrushType brushType;

  DrawingStroke({
    required this.id,
    required this.surfacePoints,
    required this.color,
    required this.width,
    required this.brushType,
  });
}
