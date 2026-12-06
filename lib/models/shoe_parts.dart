/// ==========================================
///  SHOE 3D PARTS
/// ==========================================
///
/// แอปนี้มีโมเดล 3D จริง 2 ทรง (ดูรายละเอียดที่มาใน README.md):
///
/// - "assets/shoe_nike.glb"   (ใช้กับ Nike, Converse) — 14 material
/// - "assets/shoe_adidas.glb" (ใช้กับ Adidas, Vans)   — 8 material
///
/// ทั้งสองโมเดลถูก mapping ให้มี "ชิ้นส่วนที่ปรับสีได้" 5 ชิ้นเหมือนกัน
/// (ตัวรองเท้า, ลายด้านข้าง, พื้นรองเท้า, เชือกรองเท้า, โลโก้)
/// เพื่อให้ UI สม่ำเสมอกันทุกแบรนด์ แม้ material index จริงจะต่างกันไปตามไฟล์
class ShoePart3D {
  final String id;
  final String label;

  /// ดัชนี material (ตามลำดับใน gltf.materials[]) ที่อยู่ในชิ้นส่วนนี้ — เฉพาะไฟล์ .glb ที่ mapping นี้ผูกไว้
  final List<int> materialIndices;

  const ShoePart3D({
    required this.id,
    required this.label,
    required this.materialIndices,
  });
}

/// Path ของโมเดลแต่ละทรง
const String kShoeAssetNike = 'assets/shoe_nike.glb';
const String kShoeAssetAdidas = 'assets/shoe_adidas.glb';

/// mapping สำหรับ assets/shoe_nike.glb
/// (แกะจากไฟล์จริง: Upper, Upper.001, Upper.002, Main, BottumBack, BottumBack.001,
///  BottumBack.002, Material.001, Middle Sole, Middle Sole.001, SIDEDESIGN,
///  SIDEDESIGN.001, Back(Brick), Bottum Sole)
const List<ShoePart3D> _shoePartsNike = [
  ShoePart3D(id: 'body', label: 'ตัวรองเท้า', materialIndices: [0, 2, 3, 6, 10]),
  ShoePart3D(id: 'side', label: 'ลายด้านข้าง', materialIndices: [8, 9]),
  ShoePart3D(id: 'sole', label: 'พื้นรองเท้า', materialIndices: [1, 4, 5, 12, 13]),
  ShoePart3D(id: 'laces', label: 'เชือกรองเท้า', materialIndices: [11]),
  ShoePart3D(id: 'logo', label: 'โลโก้', materialIndices: [7]),
];

/// mapping สำหรับ assets/shoe_adidas.glb
/// (แกะจากไฟล์จริง: material index 0=laces, 1=mesh, 2=caps, 3=inner, 4=sole,
///  5=stripes, 6=band, 7=patch)
const List<ShoePart3D> _shoePartsAdidas = [
  ShoePart3D(id: 'body', label: 'ตัวรองเท้า', materialIndices: [1]),
  ShoePart3D(id: 'side', label: 'ลายด้านข้าง', materialIndices: [5]),
  ShoePart3D(id: 'sole', label: 'พื้นรองเท้า', materialIndices: [4]),
  ShoePart3D(id: 'laces', label: 'เชือกรองเท้า', materialIndices: [0]),
  ShoePart3D(id: 'logo', label: 'โลโก้', materialIndices: [2, 3, 6, 7]),
];

/// ใช้รายการนี้เป็น "ตัวกำหนด id/label มาตรฐาน" สำหรับ init ค่าสีเริ่มต้นใน CustomizerState
/// (ทั้งสองโมเดลใช้ id ชุดเดียวกัน: body, side, sole, laces, logo)
const List<ShoePart3D> shoeParts = _shoePartsNike;

/// คืนรายการชิ้นส่วนที่ถูกต้องตามไฟล์โมเดลที่ระบุ
List<ShoePart3D> partsForAsset(String assetPath) {
  switch (assetPath) {
    case kShoeAssetAdidas:
      return _shoePartsAdidas;
    case kShoeAssetNike:
    default:
      return _shoePartsNike;
  }
}

ShoePart3D? findShoePart(List<ShoePart3D> parts, String id) {
  for (final part in parts) {
    if (part.id == id) return part;
  }
  return null;
}
