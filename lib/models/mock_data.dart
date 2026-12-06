import 'package:flutter/material.dart';
import 'shoe_parts.dart' show kShoeAssetNike, kShoeAssetAdidas;

/// ==========================================
///  MODEL CLASSES
/// ==========================================

class Brand {
  final String id;
  final String name;
  final String emoji; // สำรองไว้กรณีโหลดโลโก้จริงไม่สำเร็จ
  final String logoUrl; // โลโก้จริงของแบรนด์ (SVG จาก Wikimedia Commons)
  final Color brandColor; // สีประจำแบรนด์ ใช้ทำพื้นหลังวงกลมโลโก้
  final String glbAsset; // ไฟล์โมเดล 3D ที่แบรนด์นี้ใช้ (ดู lib/models/shoe_parts.dart)

  const Brand({
    required this.id,
    required this.name,
    required this.emoji,
    required this.logoUrl,
    required this.brandColor,
    required this.glbAsset,
  });
}

class ShoeModel {
  final String id;
  final String brandId;
  final String name;
  final int basePrice; // ราคาเริ่มต้น (บาท)
  final String emoji;

  const ShoeModel({
    required this.id,
    required this.brandId,
    required this.name,
    required this.basePrice,
    this.emoji = '👟',
  });
}

class ColorOption {
  final String name;
  final Color color;

  const ColorOption({required this.name, required this.color});
}

/// ==========================================
///  MOCK DATA (Hardcoded)
/// ==========================================

// หมายเหตุ: โลโก้ดึงจาก Wikimedia Commons (ไฟล์ SVG สาธารณะ ใช้เพื่ออ้างอิง/นำเสนอ Prototype)
// โมเดล 3D มี 2 ทรง (ดูที่มาใน README.md): Nike/Converse ใช้ทรง "Air Max-like",
// Adidas/Vans ใช้ทรงรองเท้าวิ่งลายเรขาคณิตด้านข้าง — ทั้งสองปรับสีได้ 5 จุดเท่ากัน
// หากทำเป็นแอปจริงเชิงพาณิชย์ ต้องขออนุญาตใช้โลโก้จากเจ้าของแบรนด์ก่อนเสมอ
const List<Brand> mockBrands = [
  Brand(
    id: 'nike',
    name: 'Nike',
    emoji: '✔️',
    brandColor: Color(0xFF111111),
    logoUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Nike_logo_1978.svg',
    glbAsset: kShoeAssetNike,
  ),
  Brand(
    id: 'adidas',
    name: 'Adidas',
    emoji: '🎽',
    brandColor: Color(0xFF000000),
    logoUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Adidas_2022_logo.svg',
    glbAsset: kShoeAssetAdidas,
  ),
  Brand(
    id: 'vans',
    name: 'Vans',
    emoji: '🛹',
    brandColor: Color(0xFFC8102E),
    logoUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Vans_(brand)_logo.svg',
    glbAsset: kShoeAssetAdidas,
  ),
  Brand(
    id: 'converse',
    name: 'Converse',
    emoji: '⭐',
    brandColor: Color(0xFF1E1E1E),
    logoUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Converse_logo.svg',
    glbAsset: kShoeAssetNike,
  ),
];

const List<ShoeModel> mockModels = [
  ShoeModel(id: 'airmax90', brandId: 'nike', name: 'Air Max 90', basePrice: 3500),
  ShoeModel(id: 'airforce1', brandId: 'nike', name: 'Air Force 1', basePrice: 3200),
  ShoeModel(id: 'superstar', brandId: 'adidas', name: 'Superstar', basePrice: 2900),
  ShoeModel(id: 'stansmith', brandId: 'adidas', name: 'Stan Smith', basePrice: 2700),
  ShoeModel(id: 'oldskool', brandId: 'vans', name: 'Old Skool', basePrice: 2200),
  ShoeModel(id: 'sk8hi', brandId: 'vans', name: 'Sk8-Hi', basePrice: 2450),
  ShoeModel(id: 'chucktaylor', brandId: 'converse', name: 'Chuck Taylor All Star', basePrice: 1990),
  ShoeModel(id: 'chuck70', brandId: 'converse', name: 'Chuck 70', basePrice: 2650),
];

// พาเลตสีให้เลือกสำหรับแต่ละชิ้นส่วน (ใช้ร่วมกับ shoeParts ใน shoe_parts.dart)
const List<ColorOption> mockColors = [
  ColorOption(name: 'ขาว', color: Colors.white),
  ColorOption(name: 'ดำ', color: Color(0xFF1B1B1B)),
  ColorOption(name: 'แดง', color: Color(0xFFE53935)),
  ColorOption(name: 'น้ำเงิน', color: Color(0xFF1E88E5)),
  ColorOption(name: 'เขียว', color: Color(0xFF43A047)),
  ColorOption(name: 'เหลือง', color: Color(0xFFFDD835)),
  ColorOption(name: 'ส้ม', color: Color(0xFFFB8C00)),
  ColorOption(name: 'ชมพู', color: Color(0xFFEC407A)),
  ColorOption(name: 'เทา', color: Color(0xFF9E9E9E)),
  ColorOption(name: 'น้ำตาล', color: Color(0xFF6D4C41)),
];

// ฟังก์ชันช่วยหา Brand จาก id
Brand? findBrand(String? brandId) {
  if (brandId == null) return null;
  try {
    return mockBrands.firstWhere((b) => b.id == brandId);
  } catch (_) {
    return null;
  }
}

// ฟังก์ชันช่วยหา Model จาก id
ShoeModel? findModel(String? modelId) {
  if (modelId == null) return null;
  try {
    return mockModels.firstWhere((m) => m.id == modelId);
  } catch (_) {
    return null;
  }
}

// ฟังก์ชันช่วยหาชื่อสีจากค่าสี (ใช้ในหน้าสรุป)
String colorName(Color color) {
  final match = mockColors.where((c) => c.color.value == color.value);
  return match.isNotEmpty ? match.first.name : 'กำหนดเอง';
}
