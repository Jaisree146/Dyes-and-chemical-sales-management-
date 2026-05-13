import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class ExactColorPage extends StatefulWidget {
  const ExactColorPage({super.key});

  @override
  State<ExactColorPage> createState() => _ExactColorPageState();
}

class _ExactColorPageState extends State<ExactColorPage>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _imageBytes;
  bool _loading = false;

  // Detected color values (extracted locally for preview)
  int _r = 0, _g = 0, _b = 0;
  String _hex = "-";
  Color _detectedColor = Colors.transparent;
  double _L = 0, _A = 0, _B = 0;

  // Server response — NEW structured format
  Map<String, dynamic>? _result;
  String? _errorMsg;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ─── Local helpers (kept for instant preview) ───

  String _rgbToHex(int r, int g, int b) {
    final rh = r.toRadixString(16).padLeft(2, '0');
    final gh = g.toRadixString(16).padLeft(2, '0');
    final bh = b.toRadixString(16).padLeft(2, '0');
    return "#${rh}${gh}${bh}".toUpperCase();
  }

  double _srgbToLinear(int c) {
    final v = c / 255.0;
    return (v <= 0.04045)
        ? (v / 12.92)
        : pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  List<double> _rgbToLab(int r, int g, int b) {
    final rr = _srgbToLinear(r);
    final gg = _srgbToLinear(g);
    final bb = _srgbToLinear(b);

    double x = rr * 0.4124 + gg * 0.3576 + bb * 0.1805;
    double y = rr * 0.2126 + gg * 0.7152 + bb * 0.0722;
    double z = rr * 0.0193 + gg * 0.1192 + bb * 0.9505;

    x *= 100.0;
    y *= 100.0;
    z *= 100.0;

    const refX = 95.047, refY = 100.000, refZ = 108.883;
    double fx = x / refX, fy = y / refY, fz = z / refZ;

    double f(double t) => (t > 0.008856)
        ? pow(t, 1.0 / 3.0).toDouble()
        : (7.787 * t + 16.0 / 116.0);

    fx = f(fx);
    fy = f(fy);
    fz = f(fz);

    return [116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz)];
  }

  Future<ui.Image> _decodeUiImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<List<int>> _extractExactRGBFromCenter(Uint8List bytes,
      {double cropRatio = 0.35, int step = 3}) async {
    final uiImage = await _decodeUiImage(bytes);
    final byteData =
        await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) throw Exception("Failed to read pixel data");

    final width = uiImage.width, height = uiImage.height;
    final cropW = max(1, (width * cropRatio).toInt());
    final cropH = max(1, (height * cropRatio).toInt());
    final startX = ((width - cropW) / 2).floor();
    final startY = ((height - cropH) / 2).floor();
    final data = byteData.buffer.asUint8List();

    int sumR = 0, sumG = 0, sumB = 0, count = 0;
    for (int y = startY; y < startY + cropH; y += step) {
      for (int x = startX; x < startX + cropW; x += step) {
        final idx = (y * width + x) * 4;
        sumR += data[idx];
        sumG += data[idx + 1];
        sumB += data[idx + 2];
        count++;
      }
    }
    return [
      (sumR / count).round(),
      (sumG / count).round(),
      (sumB / count).round()
    ];
  }

  // ─── Quality helpers ───

  String _qualityLabel(double deltaE) {
    if (deltaE < 2) return "Excellent";
    if (deltaE < 5) return "Good";
    if (deltaE < 10) return "Acceptable";
    return "Poor";
  }

  Color _qualityColor(double deltaE) {
    if (deltaE < 2) return const Color(0xFF00C853);
    if (deltaE < 5) return const Color(0xFF2196F3);
    if (deltaE < 10) return const Color(0xFFFFA726);
    return const Color(0xFFEF5350);
  }

  IconData _qualityIcon(double deltaE) {
    if (deltaE < 2) return Icons.verified_rounded;
    if (deltaE < 5) return Icons.thumb_up_rounded;
    if (deltaE < 10) return Icons.info_rounded;
    return Icons.warning_rounded;
  }

  // ─── Pick image, show preview, then call backend ───

  Future<void> _pickImage(ImageSource source) async {
    try {
      setState(() {
        _loading = true;
        _result = null;
        _errorMsg = null;
      });

      final XFile? picked =
          await _picker.pickImage(source: source, imageQuality: 95);
      if (picked == null) {
        setState(() => _loading = false);
        return;
      }

      final bytes = await picked.readAsBytes();

      // ── instant local preview ──
      final rgb = await _extractExactRGBFromCenter(bytes);
      final r = rgb[0], g = rgb[1], b = rgb[2];
      final lab = _rgbToLab(r, g, b);

      setState(() {
        _imageBytes = bytes;
        _r = r;
        _g = g;
        _b = b;
        _hex = _rgbToHex(r, g, b);
        _detectedColor = Color.fromARGB(255, r, g, b);
        _L = lab[0];
        _A = lab[1];
        _B = lab[2];
      });

      // ── call backend for ML recommendation using LAB values ──
      final result = await ApiService.getColorRecommendation(
        lab[0],
        lab[1],
        lab[2],
      );

      setState(() {
        _result = result;
      });
    } catch (e) {
      setState(() => _errorMsg = e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("❌ Error: $e"),
              backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  // ─────────────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        title: const Text("Dye Recommendation",
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
        backgroundColor: const Color(0xFF1A2B4A),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImagePickers(),
            const SizedBox(height: 16),
            if (_loading) _buildLoadingState(),
            if (_imageBytes != null && !_loading) ...[
              _buildSelectedImage(),
              const SizedBox(height: 16),
              _buildColorPreview(),
              const SizedBox(height: 16),
              _buildLabValues(),
            ],
            if (_errorMsg != null) ...[
              const SizedBox(height: 16),
              _buildErrorCard(),
            ],
            if (_result != null && !_loading) ...[
              const SizedBox(height: 20),
              _buildMLPredictionCard(),
              const SizedBox(height: 14),
              _buildBestMatchCard(),
              const SizedBox(height: 14),
              _buildFinalResultCard(),
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ── Camera / Gallery buttons ──
  Widget _buildImagePickers() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A2B4A), Color(0xFF2D4A7A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A2B4A).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.color_lens_rounded, color: Colors.white70, size: 36),
          const SizedBox(height: 8),
          const Text("Upload or Capture a Color Sample",
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      _loading ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: const Text("Camera",
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1A2B4A),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      _loading ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 20),
                  label: const Text("Gallery",
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B4D8),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loading state ──
  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.15),
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2B4A).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1A2B4A),
                      strokeWidth: 3,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text("Analyzing color...",
              style: TextStyle(
                  color: Color(0xFF1A2B4A),
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text("Running ML model & finding best dye match",
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
        ],
      ),
    );
  }

  // ── Selected image ──
  Widget _buildSelectedImage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Selected Image", Icons.image_rounded),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.memory(_imageBytes!,
              height: 200, width: double.infinity, fit: BoxFit.cover),
        ),
      ],
    );
  }

  // ── Color preview box ──
  Widget _buildColorPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Selected Color", Icons.palette_rounded),
        const SizedBox(height: 10),
        Container(
          height: 90,
          decoration: BoxDecoration(
            color: _detectedColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(width: 1.5, color: Colors.black12),
            boxShadow: [
              BoxShadow(
                color: _detectedColor.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: (_detectedColor.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white)
                    .withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_hex,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _detectedColor.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                    letterSpacing: 1.5,
                  )),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _colorInfoChip("R", _r.toString(), Colors.red.shade400),
              _colorInfoChip("G", _g.toString(), Colors.green.shade400),
              _colorInfoChip("B", _b.toString(), Colors.blue.shade400),
            ],
          ),
        ),
      ],
    );
  }

  Widget _colorInfoChip(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 14))),
        ),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      ],
    );
  }

  // ── LAB values card ──
  Widget _buildLabValues() {
    final labValues = _result != null
        ? (_result!['lab'] as List)
            .map((e) => (e as num).toDouble())
            .toList()
        : [_L, _A, _B];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.science_rounded,
                    size: 18, color: Color(0xFF6C63FF)),
              ),
              const SizedBox(width: 10),
              const Text("CIELAB Values",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _labChip("L*", labValues[0].toStringAsFixed(2),
                  const Color(0xFF6C63FF)),
              const SizedBox(width: 10),
              _labChip("a*", labValues[1].toStringAsFixed(2),
                  const Color(0xFFE91E63)),
              const SizedBox(width: 10),
              _labChip("b*", labValues[2].toStringAsFixed(2),
                  const Color(0xFFFF9800)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _labChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Colors.grey.shade800)),
          ],
        ),
      ),
    );
  }

  // ── Error card ──
  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.red.shade400, size: 24),
          const SizedBox(width: 12),
          Expanded(
              child: Text(_errorMsg!,
                  style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  // ── ML Prediction card ──
  Widget _buildMLPredictionCard() {
    final mlPrediction = _result!['ml_prediction'] as String;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF6C63FF).withValues(alpha: 0.05),
            const Color(0xFF6C63FF).withValues(alpha: 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.psychology_rounded,
                    size: 20, color: Color(0xFF6C63FF)),
              ),
              const SizedBox(width: 10),
              const Text("ML Prediction",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2B4A))),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: Color(0xFF6C63FF), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(mlPrediction,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6C63FF))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Best Match card ──
  Widget _buildBestMatchCard() {
    final bestMatch = _result!['best_match'] as Map<String, dynamic>;
    final bestDye = bestMatch['dye'] as String;
    final bestDeltaE = (bestMatch['delta_e'] as num).toDouble();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF00B4D8).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.search_rounded,
                    size: 20, color: Color(0xFF00B4D8)),
              ),
              const SizedBox(width: 10),
              const Text("Closest Match (by ΔE)",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2B4A))),
            ],
          ),
          const SizedBox(height: 14),
          _infoRow(Icons.science_rounded, "Dye", bestDye),
          const SizedBox(height: 10),
          _infoRow(Icons.straighten_rounded, "ΔE",
              bestDeltaE.toStringAsFixed(2)),
        ],
      ),
    );
  }

  // ── FINAL RESULT — Decision-based UI ──
  Widget _buildFinalResultCard() {
    final finalResult = _result!['final_result'] as Map<String, dynamic>;
    final type = finalResult['type'] as String;
    final deltaE = (finalResult['delta_e'] as num).toDouble();
    final quality = _qualityLabel(deltaE);
    final qColor = _qualityColor(deltaE);
    final qIcon = _qualityIcon(deltaE);

    final bool isSingle = type == "single";

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isSingle
              ? [const Color(0xFF00C853), const Color(0xFF00E676)]
              : [const Color(0xFFFF6D00), const Color(0xFFFF9100)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: (isSingle
                    ? const Color(0xFF00C853)
                    : const Color(0xFFFF6D00))
                .withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                          isSingle
                              ? Icons.check_circle_rounded
                              : Icons.merge_type_rounded,
                          color: Colors.white,
                          size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isSingle
                            ? "✅ Final Recommendation"
                            : "⚠️ Mix Recommended",
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                  ],
                ),
                if (!isSingle) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                        "Single dye not sufficient — mix required",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ],
            ),
          ),

          // Content
          Container(
            margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSingle) ...[
                  _finalInfoRow(Icons.science_rounded, "Recommended Dye",
                      finalResult['dye'] as String, const Color(0xFF00C853)),
                ] else ...[
                  _finalInfoRow(
                      Icons.science_rounded,
                      "Dye 1",
                      "${finalResult['dye1']} (${((finalResult['ratio1'] as num).toDouble() * 100).toStringAsFixed(0)}%)",
                      const Color(0xFFFF6D00)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(width: 46),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text("+ MIX",
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade500)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _finalInfoRow(
                      Icons.science_rounded,
                      "Dye 2",
                      "${finalResult['dye2']} (${((finalResult['ratio2'] as num).toDouble() * 100).toStringAsFixed(0)}%)",
                      const Color(0xFFE65100)),
                ],
                const SizedBox(height: 16),
                // Delta E + Quality
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: qColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: qColor.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(qIcon, color: qColor, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                "📊 Accuracy: ΔE = ${deltaE.toStringAsFixed(2)}",
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey.shade800)),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: qColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(quality,
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: qColor)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Shared helper widgets ───

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1A2B4A), size: 20),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A2B4A))),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade500),
        const SizedBox(width: 10),
        Text("$label: ",
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600)),
        Expanded(
          child: Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A2B4A))),
        ),
      ],
    );
  }

  Widget _finalInfoRow(
      IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2B4A))),
            ],
          ),
        ),
      ],
    );
  }
}