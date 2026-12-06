import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/mock_data.dart';
import '../models/shoe_parts.dart';
import '../state/customizer_state.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/pill_badge.dart';
import '../widgets/shoe_model_viewer.dart';

/// หน้า 5: สรุปออเดอร์และยืนยันการสั่งซื้อ
/// แสดงโมเดล 3D พร้อมสี สติกเกอร์ และลายวาดที่ผู้ใช้ออกแบบไว้
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CustomizerState>();
    final model = findModel(state.selectedModelId);
    final brand = findBrand(model?.brandId);
    final assetPath = brand?.glbAsset ?? kShoeAssetNike;
    final parts = partsForAsset(assetPath);

    return Scaffold(
      appBar: AppBar(title: const Text('สรุปออเดอร์')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    // ===== โมเดล 3D รองเท้าที่ออกแบบเสร็จ =====
                    Container(
                      width: double.infinity,
                      height: 240,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.25),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(3),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: ColoredBox(
                          color: Colors.white,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ShoeModelViewer(
                                assetPath: assetPath,
                                parts: parts,
                                initialColors: state.partColors,
                                autoRotate: false,
                                cameraControls: true,
                                stickers: state.stickers,
                                drawingStrokes: state.drawingStrokes,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                model?.name ?? 'รองเท้าที่ออกแบบ',
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              PillBadge(text: 'ราคาเริ่มต้น ${model?.basePrice ?? 0} ฿', icon: Icons.sell_outlined),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'สรุปสีที่เลือก',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.06),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: List.generate(shoeParts.length, (i) {
                          final part = shoeParts[i];
                          final color = state.colorOf(part.id);
                          return Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(part.label, style: Theme.of(context).textTheme.bodyMedium),
                                  Row(
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.black.withOpacity(0.08)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        colorName(color),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (i != shoeParts.length - 1) ...[
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                              ],
                            ],
                          );
                        }),
                      ),
                    ),
                    if (state.hasDecorations) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.primary.withOpacity(0.12)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_outlined),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'สติกเกอร์ ${state.stickers.length} ชิ้น • ลายวาด ${state.drawingStrokes.length} เส้น',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ===== แถบราคาสุทธิ + ปุ่ม Checkout (ปักหมุดด้านล่าง) =====
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.08),
                    blurRadius: 24,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ราคาสุทธิ', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textGray)),
                      Text(
                        '${model?.basePrice ?? 0} ฿',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: 'ยืนยันสั่งซื้อ',
                    trailingIcon: Icons.shopping_bag_outlined,
                    onPressed: () => _showThankYouDialog(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showThankYouDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 20),
                Text(
                  'ขอบคุณสำหรับการสั่งซื้อ!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  'คำสั่งซื้อของคุณถูกบันทึกเรียบร้อยแล้ว\nทีมงานจะเริ่มผลิตรองเท้าตามแบบที่คุณออกแบบไว้',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textGray),
                ),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'กลับหน้าแรก',
                  height: 50,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    context.read<CustomizerState>().resetDesign();
                    Navigator.of(context).pushNamedAndRemoveUntil('/brands', (route) => false);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
