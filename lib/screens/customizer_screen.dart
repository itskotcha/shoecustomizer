import 'dart:typed_data';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/custom_design.dart';
import '../models/mock_data.dart';
import '../models/shoe_parts.dart';
import '../state/customizer_state.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import '../widgets/shoe_model_viewer.dart';

/// หน้า 3D Customization Studio
/// รองรับปรับสี, นำเข้าสติกเกอร์ และวาดลายบนพื้นที่รองเท้า
class CustomizerScreen extends StatefulWidget {
  const CustomizerScreen({super.key});

  @override
  State<CustomizerScreen> createState() => _CustomizerScreenState();
}

class _CustomizerScreenState extends State<CustomizerScreen> {
  bool _initialized = false;
  final GlobalKey<ShoeModelViewerState> _viewerKey = GlobalKey<ShoeModelViewerState>();
  final ImagePicker _imagePicker = ImagePicker();
  CustomizerTool _tool = CustomizerTool.color;
  String? _selectedStickerId;
  String? _pendingStickerId;
  Uint8List? _pendingStickerBytes;

  Future<void> _importSticker() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 900,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      _prepareSticker(bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถเปิดรูปนี้ได้ กรุณาลองเลือกรูปอื่น')),
      );
    }
  }

  void _prepareSticker(Uint8List bytes) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    setState(() {
      _tool = CustomizerTool.sticker;
      _selectedStickerId = null;
      _pendingStickerId = id;
      _pendingStickerBytes = bytes;
    });
    _viewerKey.currentState?.setEditorTool(CustomizerTool.sticker);
    _viewerKey.currentState?.prepareSticker(id, bytes);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('แตะตำแหน่งบนผิวรองเท้าเพื่อวางสติกเกอร์')),
    );
  }

  void _handleStickerPlaced(String id, String surface) {
    if (_pendingStickerId != id || _pendingStickerBytes == null) return;
    context.read<CustomizerState>().addSticker(
          id: id,
          imageBytes: _pendingStickerBytes!,
          surface: surface,
        );
    setState(() {
      _selectedStickerId = id;
      _pendingStickerId = null;
      _pendingStickerBytes = null;
    });
  }

  void _updateSelectedSticker(
    CustomizerState state, {
    double? scale,
    double? rotation,
  }) {
    final id = _selectedStickerId;
    if (id == null) return;
    state.updateSticker(id, scale: scale, rotation: rotation);
    final matches = state.stickers.where((item) => item.id == id);
    if (matches.isNotEmpty) {
      _viewerKey.currentState?.updateStickerTransform(matches.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modelId = ModalRoute.of(context)?.settings.arguments as String?;
    final model = findModel(modelId);
    final brand = findBrand(model?.brandId);
    final assetPath = brand?.glbAsset ?? kShoeAssetNike;
    final parts = partsForAsset(assetPath);

    if (!_initialized && modelId != null) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<CustomizerState>().setModel(modelId);
      });
    }

    final state = context.read<CustomizerState>();
    final canRotateModel = _tool == CustomizerTool.color;

    return Scaffold(
      appBar: AppBar(title: Text(model?.name ?? 'ออกแบบรองเท้า')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: 280,
                    margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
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
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: ColoredBox(
                          color: Colors.white,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ShoeModelViewer(
                                key: _viewerKey,
                                assetPath: assetPath,
                                parts: parts,
                                initialColors: state.partColors,
                                cameraControls: canRotateModel,
                                autoRotate: false,
                                decorationEditable: true,
                                tool: _tool,
                                brushColor: state.brushColor,
                                brushSize: state.brushSize,
                                brushType: state.brushType,
                                stickers: state.stickers,
                                drawingStrokes: state.drawingStrokes,
                                selectedStickerId: _selectedStickerId,
                                onStickerSelected: (id) {
                                  setState(() => _selectedStickerId = id);
                                },
                                onStickerPlaced: _handleStickerPlaced,
                                onStickerMoved: (id, surface) {
                                  state.updateSticker(id, surface: surface);
                                },
                                onStrokeStarted: state.startSurfaceStroke,
                                onStrokePointAdded: state.appendSurfaceStrokePoint,
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: _ModeHint(tool: _tool, canRotateModel: canRotateModel),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ToolSelector(
                    selectedTool: _tool,
                    onSelected: (tool) {
                      setState(() {
                        _tool = tool;
                        if (tool != CustomizerTool.sticker) _selectedStickerId = null;
                      });
                      _viewerKey.currentState?.setEditorTool(tool);
                    },
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Consumer<CustomizerState>(
                      builder: (context, liveState, _) => switch (_tool) {
                        CustomizerTool.color => _buildColorPanel(
                            context,
                            liveState,
                            parts,
                            liveState.colorOf(liveState.selectedPartId),
                          ),
                        CustomizerTool.sticker => _buildStickerPanel(context, liveState),
                        CustomizerTool.draw => _buildDrawingPanel(context, liveState),
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: GradientButton(
              label: 'ถัดไป',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => Navigator.of(context).pushNamed('/summary'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorPanel(
    BuildContext context,
    CustomizerState state,
    List<ShoePart3D> parts,
    Color selectedColor,
  ) {
    return Column(
      key: const ValueKey('color-panel'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'เลือกชิ้นส่วนที่ต้องการปรับสี',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _PartSelectorRow(
          parts: parts,
          selectedPartId: state.selectedPartId,
          onPartSelected: state.selectPart,
        ),
        const SizedBox(height: 20),
        _ColorHeader(title: 'เลือกสี', color: selectedColor),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: HueRingPicker(
            pickerColor: selectedColor,
            colorPickerHeight: 205,
            hueRingStrokeWidth: 22,
            enableAlpha: false,
            displayThumbColor: true,
            onColorChanged: (color) {
              final partId = state.selectedPartId;
              state.selectColorForCurrentPart(color);
              _viewerKey.currentState?.applyColor(partId, color);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStickerPanel(BuildContext context, CustomizerState state) {
    final hasSelection = _selectedStickerId != null &&
        state.stickers.any((sticker) => sticker.id == _selectedStickerId);

    return Padding(
      key: const ValueKey('sticker-panel'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withOpacity(0.15)),
            ),
            child: const Row(
              children: [
                Icon(Icons.touch_app_outlined),
                SizedBox(width: 12),
                Expanded(
                  child: Text('นำเข้ารูปแล้วแตะบนรองเท้าเพื่อวาง • ลากสติกเกอร์เพื่อย้ายบนผิวรองเท้า'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _importSticker,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('นำเข้ารูปเป็นสติกเกอร์'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_pendingStickerId != null) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.ads_click_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(child: Text('พร้อมวางแล้ว — แตะบนตัวรองเท้า')),
              ],
            ),
          ],
          if (state.stickers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasSelection
                        ? () {
                            final source = state.stickers.firstWhere(
                              (sticker) => sticker.id == _selectedStickerId,
                            );
                            _prepareSticker(source.imageBytes);
                          }
                        : null,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('ทำสำเนา'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasSelection
                        ? () {
                            _viewerKey.currentState?.removeSticker(_selectedStickerId!);
                            state.removeSticker(_selectedStickerId!);
                            setState(() => _selectedStickerId = null);
                          }
                        : null,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('ลบ'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hasSelection
                  ? 'เลือกสติกเกอร์แล้ว • ทั้งหมด ${state.stickers.length} ชิ้น'
                  : 'แตะสติกเกอร์บนรองเท้าเพื่อเลือก • ทั้งหมด ${state.stickers.length} ชิ้น',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textGray),
            ),
          ],
          if (hasSelection) ...[
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final sticker = state.stickers.firstWhere(
                (item) => item.id == _selectedStickerId,
              );
              return Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 72, child: Text('ขนาด')),
                      Expanded(
                        child: Slider(
                          value: sticker.scale,
                          min: 0.35,
                          max: 3.2,
                          onChanged: (value) => _updateSelectedSticker(state, scale: value),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 72, child: Text('หมุน')),
                      Expanded(
                        child: Slider(
                          value: sticker.rotation,
                          min: -3.14159,
                          max: 3.14159,
                          onChanged: (value) => _updateSelectedSticker(state, rotation: value),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildDrawingPanel(BuildContext context, CustomizerState state) {
    return Padding(
      key: const ValueKey('drawing-panel'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ColorHeader(title: 'สีปากกา', color: state.brushColor, horizontalPadding: 0),
          const SizedBox(height: 8),
          Center(
            child: HueRingPicker(
              pickerColor: state.brushColor,
              colorPickerHeight: 180,
              hueRingStrokeWidth: 20,
              enableAlpha: false,
              displayThumbColor: true,
              onColorChanged: (color) {
                state.setBrushColor(color);
                _viewerKey.currentState?.setBrush(color: color);
              },
            ),
          ),
          const SizedBox(height: 12),
          Text('หัวปากกา', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _BrushChip(type: BrushType.round, label: 'กลม', icon: Icons.circle, state: state, onChanged: _setBrushType),
                _BrushChip(type: BrushType.marker, label: 'มาร์กเกอร์', icon: Icons.edit, state: state, onChanged: _setBrushType),
                _BrushChip(type: BrushType.highlighter, label: 'ไฮไลต์', icon: Icons.border_color, state: state, onChanged: _setBrushType),
                _BrushChip(type: BrushType.spray, label: 'สเปรย์', icon: Icons.blur_on, state: state, onChanged: _setBrushType),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.line_weight_rounded, size: 20),
              const SizedBox(width: 8),
              const Text('ขนาด'),
              Expanded(
                child: Slider(
                  value: state.brushSize,
                  min: 2,
                  max: 28,
                  divisions: 26,
                  label: state.brushSize.round().toString(),
                  onChanged: (value) {
                    state.setBrushSize(value);
                    _viewerKey.currentState?.setBrush(size: value);
                  },
                ),
              ),
              SizedBox(
                width: 30,
                height: 30,
                child: Center(
                  child: Container(
                    width: state.brushSize.clamp(4, 26).toDouble(),
                    height: state.brushSize.clamp(4, 26).toDouble(),
                    decoration: BoxDecoration(color: state.brushColor, shape: BoxShape.circle),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.drawingStrokes.isEmpty
                      ? null
                      : () {
                          final id = state.undoLastStroke();
                          if (id != null) _viewerKey.currentState?.removeStroke(id);
                        },
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('ย้อนกลับ'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.drawingStrokes.isEmpty
                      ? null
                      : () {
                          state.clearDrawing();
                          _viewerKey.currentState?.clearDrawing();
                        },
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('ล้างลายวาด'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _setBrushType(BrushType type) {
    context.read<CustomizerState>().setBrushType(type);
    _viewerKey.currentState?.setBrush(type: type);
  }
}

class _ToolSelector extends StatelessWidget {
  final CustomizerTool selectedTool;
  final ValueChanged<CustomizerTool> onSelected;

  const _ToolSelector({required this.selectedTool, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SegmentedButton<CustomizerTool>(
        segments: const [
          ButtonSegment(value: CustomizerTool.color, icon: Icon(Icons.palette_outlined), label: Text('สี')),
          ButtonSegment(value: CustomizerTool.sticker, icon: Icon(Icons.photo_library_outlined), label: Text('สติกเกอร์')),
          ButtonSegment(value: CustomizerTool.draw, icon: Icon(Icons.brush_outlined), label: Text('ปากกา')),
        ],
        selected: {selectedTool},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => onSelected(selection.first),
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
      ),
    );
  }
}

class _ModeHint extends StatelessWidget {
  final CustomizerTool tool;
  final bool canRotateModel;

  const _ModeHint({required this.tool, required this.canRotateModel});

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (tool) {
      CustomizerTool.color when !canRotateModel => (Icons.lock_outline_rounded, 'ล็อกมุมมองแล้ว'),
      CustomizerTool.color => (Icons.threesixty, 'ลากเพื่อหมุน'),
      CustomizerTool.sticker => (Icons.open_with_rounded, 'ลากสติกเกอร์'),
      CustomizerTool.draw => (Icons.brush_outlined, 'วาดบนรองเท้า'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.42),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}

class _ColorHeader extends StatelessWidget {
  final String title;
  final Color color;
  final double horizontalPadding;

  const _ColorHeader({required this.title, required this.color, this.horizontalPadding = 20});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const Spacer(),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black.withOpacity(0.1)),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '#${color.value.toRadixString(16).substring(2).toUpperCase()}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textGray,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _BrushChip extends StatelessWidget {
  final BrushType type;
  final String label;
  final IconData icon;
  final CustomizerState state;
  final ValueChanged<BrushType> onChanged;

  const _BrushChip({
    required this.type,
    required this.label,
    required this.icon,
    required this.state,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = state.brushType == type;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onChanged(type),
        avatar: Icon(icon, size: 18, color: selected ? Colors.white : AppColors.textDark),
        label: Text(label),
        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textDark),
        selectedColor: AppColors.primary,
      ),
    );
  }
}

class _PartSelectorRow extends StatelessWidget {
  final List<ShoePart3D> parts;
  final String selectedPartId;
  final ValueChanged<String> onPartSelected;

  const _PartSelectorRow({
    required this.parts,
    required this.selectedPartId,
    required this.onPartSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: parts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final part = parts[index];
          final selected = part.id == selectedPartId;
          return GestureDetector(
            onTap: () => onPartSelected(part.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                gradient: selected ? AppColors.primaryGradient : null,
                color: selected ? null : AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? Colors.transparent : AppColors.primary.withOpacity(0.2),
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                part.label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
