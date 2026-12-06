import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/customizer_state.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/brand_selection_screen.dart';
import 'screens/model_selection_screen.dart';
import 'screens/customizer_screen.dart';
import 'screens/summary_screen.dart';

void main() {
  runApp(const ShoeCustomizerApp());
}

/// โครงสร้าง Route ทั้งหมดของแอป:
/// / (splash) -> /brands -> /models (รับ brandId) -> /customizer (รับ modelId) -> /summary
///
/// CustomizerState ถูกสร้างไว้ที่ระดับบนสุด (ChangeNotifierProvider ครอบ MaterialApp)
/// เพื่อให้หน้า customizer และ summary ใช้ state ร่วมกันได้ผ่าน provider
class ShoeCustomizerApp extends StatelessWidget {
  const ShoeCustomizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CustomizerState(),
      child: MaterialApp(
        title: 'Shoe Studio',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/brands': (context) => const BrandSelectionScreen(),
          '/models': (context) => const ModelSelectionScreen(),
          '/customizer': (context) => const CustomizerScreen(),
          '/summary': (context) => const SummaryScreen(),
        },
      ),
    );
  }
}
