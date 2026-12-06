import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

/// แสดงโลโก้แบรนด์จริง (SVG) โดยดึงเองผ่าน http เพื่อควบคุม error handling ได้เต็มที่
/// ถ้าโหลดไม่สำเร็จ (เน็ตหลุด/ลิงก์เสีย) จะ fallback ไปแสดง emoji แทนอัตโนมัติ
/// ไม่ทำให้แอปพังหรือค้าง
class BrandLogo extends StatefulWidget {
  final String url;
  final Color color;
  final String fallbackEmoji;
  final double size;

  const BrandLogo({
    super.key,
    required this.url,
    required this.color,
    required this.fallbackEmoji,
    this.size = 32,
  });

  @override
  State<BrandLogo> createState() => _BrandLogoState();
}

class _BrandLogoState extends State<BrandLogo> {
  late Future<String?> _svgFuture;

  @override
  void initState() {
    super.initState();
    _svgFuture = _fetchSvg();
  }

  Future<String?> _fetchSvg() async {
    try {
      final response = await http.get(Uri.parse(widget.url)).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) return response.body;
    } catch (_) {
      // เน็ตหลุด/ลิงก์เสีย/timeout — ปล่อยให้ fallback เป็น emoji
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _svgFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: SizedBox(
                width: widget.size * 0.5,
                height: widget.size * 0.5,
                child: CircularProgressIndicator(strokeWidth: 2, color: widget.color.withOpacity(0.4)),
              ),
            ),
          );
        }

        final svgString = snapshot.data;
        if (svgString == null) {
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: Text(widget.fallbackEmoji, style: TextStyle(fontSize: widget.size * 0.65)),
            ),
          );
        }

        return SvgPicture.string(
          svgString,
          width: widget.size,
          height: widget.size,
          colorFilter: ColorFilter.mode(widget.color, BlendMode.srcIn),
        );
      },
    );
  }
}
