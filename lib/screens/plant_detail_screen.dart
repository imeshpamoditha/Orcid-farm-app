import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/care_log_model.dart';
import '../models/daily_record_model.dart';
import '../models/plant_model.dart';
import '../providers/plant_provider.dart';
import '../providers/sensor_provider.dart';
import '../services/ai_service.dart';
import '../services/digital_twin_service.dart';
import '../widgets/digital_twin_card.dart';
import '../widgets/disease_result_card.dart';
import '../widgets/health_graph.dart';

class PlantDetailScreen extends StatefulWidget {
  final PlantModel plant;
  const PlantDetailScreen({super.key, required this.plant});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  final AiService _aiService = AiService();
  final DigitalTwinService _twinService = DigitalTwinService();

  List<DailyRecordModel> _records = [];
  List<CareLogModel> _careLogs = [];
  AiResult? _lastAiResult;
  bool _isLoadingRecords = true;
  bool _isAnalyzing = false;
  DigitalTwinResult? _twinResult;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _aiService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoadingRecords = true);
    if (widget.plant.id == null) return;
    final provider = context.read<PlantProvider>();
    final sensor = context.read<SensorProvider>();
    final records =
        await provider.getRecentDailyRecords(widget.plant.id!, 14);
    final logs =
        await provider.getCareLogs(widget.plant.id!, limit: 7);
    final twin = _twinService.calculate(
      soilMoisture:
          sensor.getSoilForTopic(widget.plant.soilTopic),
      temperature: sensor.temperature,
      humidity: sensor.humidity,
      recentRecords: records.take(7).toList(),
    );

    if (mounted) {
      setState(() {
        _records = records;
        _careLogs = logs;
        _twinResult = twin;
        if (records.isNotEmpty) {
          // records are sorted ASC — last entry is the most recent
          final latest = records.last;
          _lastAiResult = AiResult(
            diseaseLabel: latest.diseaseResult,
            healthScore: latest.healthScore,
            treatment: AiService.getTreatment(latest.diseaseResult),
          );
        }
        _isLoadingRecords = false;
      });
    }
  }

  Future<void> _captureAndAnalyze() async {
    final cameraStatus = await Permission.camera.request();
    if (!cameraStatus.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Camera permission is required')),
        );
      }
      return;
    }

    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No camera available')),
        );
      }
      return;
    }

    if (!mounted) return;
    final navigator = Navigator.of(context);
    final imagePath = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => _CameraScreen(camera: cameras.first),
      ),
    );

    if (imagePath == null || !mounted) return;

    setState(() => _isAnalyzing = true);

    try {
      final result = await _aiService.analyzeImage(imagePath);

      if (!mounted) return;

      final now = DateTime.now().toIso8601String().split('T').first;
      final record = DailyRecordModel(
        plantId: widget.plant.id!,
        date: now,
        healthScore: result.healthScore,
        diseaseResult: result.diseaseLabel,
        confidence: 0.0,
        imagePath: imagePath,
      );

      await context.read<PlantProvider>().addDailyRecord(record);

      setState(() {
        _lastAiResult = result;
        _isAnalyzing = false;
      });

      // Reload graph/history data, then re-apply the fresh result so
      // _loadData() cannot overwrite it with an older DB entry.
      await _loadData();
      if (mounted) {
        setState(() => _lastAiResult = result);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Analysis failed: $e')),
        );
      }
    }
  }

  Future<void> _logCare(String action) async {
    if (widget.plant.id == null) return;
    final now = DateTime.now().toIso8601String().split('T').first;
    final log = CareLogModel(
      plantId: widget.plant.id!,
      date: now,
      action: action,
    );
    await context.read<PlantProvider>().addCareLog(log);
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$action logged successfully'),
          backgroundColor: AppTheme.primaryColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(widget.plant.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoadingRecords
          ? const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.primaryColor))
          : RefreshIndicator(
              color: AppTheme.primaryColor,
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  // ── Soil Moisture ──────────────────────────
                  _buildSectionLabel('Live Soil Moisture'),
                  const SizedBox(height: 10),
                  _SoilMoistureCard(
                      soilTopic: widget.plant.soilTopic),
                  const SizedBox(height: 20),

                  // ── Digital Twin ──────────────────────────
                  _buildSectionLabel('Digital Twin Prediction'),
                  const SizedBox(height: 10),
                  if (_twinResult != null)
                    DigitalTwinCard(result: _twinResult!)
                  else
                    const SizedBox.shrink(),
                  const SizedBox(height: 20),

                  // ── Health Graph ──────────────────────────
                  _buildSectionLabel('Health History'),
                  const SizedBox(height: 10),
                  HealthGraph(records: _records),
                  const SizedBox(height: 20),

                  // ── Capture Button ────────────────────────
                  _buildSectionLabel('Disease Detection'),
                  const SizedBox(height: 10),
                  _CaptureButton(
                    onPressed:
                        _isAnalyzing ? null : _captureAndAnalyze,
                    isAnalyzing: _isAnalyzing,
                  ),
                  if (_isAnalyzing)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        children: [
                          const LinearProgressIndicator(
                            color: AppTheme.primaryColor,
                            backgroundColor: Color(0xFFE8F5E9),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Analyzing leaf patches...',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_lastAiResult != null && !_isAnalyzing) ...[
                    const SizedBox(height: 14),
                    DiseaseResultCard(result: _lastAiResult!),
                  ],
                  const SizedBox(height: 20),

                  // ── Care Log ──────────────────────────────
                  _buildSectionLabel('Care Log'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _CareButton(
                          label: 'Log Watering',
                          emoji: '💧',
                          color: const Color(0xFF1565C0),
                          onTap: () => _logCare('Watered'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CareButton(
                          label: 'Log Fertilizing',
                          emoji: '🌱',
                          color: AppTheme.primaryColor,
                          onTap: () => _logCare('Fertilized'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_careLogs.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Center(
                        child: Text(
                          'No care logs yet.\nStart by logging watering or fertilizing.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        children: _careLogs
                            .map((log) => _CareLogTile(log: log))
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionLabel(String label) => Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
        ),
      );
}

// ── Soil Moisture Card ─────────────────────────────────────────────
class _SoilMoistureCard extends StatelessWidget {
  final String soilTopic;
  const _SoilMoistureCard({required this.soilTopic});

  Color _gaugeColor(double v) {
    if (v > 60) return const Color(0xFF1565C0);
    if (v > 40) return AppTheme.successColor;
    if (v > 30) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  String _statusText(double v) {
    if (v > 60) return 'Well Hydrated 💧';
    if (v > 40) return 'Good 🌿';
    if (v > 30) return 'Needs Water 🟡';
    return 'Critical — Water Now! 🔴';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SensorProvider>(
      builder: (context, sensor, _) {
        final moisture = sensor.getSoilForTopic(soilTopic);
        final color = _gaugeColor(moisture);
        return Container(
          decoration: AppTheme.cardDecoration,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: moisture / 100,
                        strokeWidth: 14,
                        backgroundColor:
                            color.withValues(alpha: 0.12),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(color),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${moisture.toStringAsFixed(1)}%',
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                        Text(
                          'Moisture',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _statusText(moisture),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Capture Button ─────────────────────────────────────────────────
class _CaptureButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isAnalyzing;
  const _CaptureButton(
      {required this.onPressed, required this.isAnalyzing});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isAnalyzing
                ? [Colors.grey.shade400, Colors.grey.shade500]
                : [
                    const Color(0xFF00897B),
                    const Color(0xFF00695C),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: isAnalyzing
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF00897B).withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📷', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Text(
              isAnalyzing ? 'Analyzing...' : 'Capture Leaf Image',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Care Button ────────────────────────────────────────────────────
class _CareButton extends StatelessWidget {
  final String label;
  final String emoji;
  final Color color;
  final VoidCallback onTap;
  const _CareButton({
    required this.label,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Care Log Tile ──────────────────────────────────────────────────
class _CareLogTile extends StatelessWidget {
  final CareLogModel log;
  const _CareLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final isWater = log.action == 'Watered';
    final color = isWater
        ? const Color(0xFF1565C0)
        : AppTheme.primaryColor;
    final icon =
        isWater ? Icons.water_drop_rounded : Icons.eco_rounded;

    String dateStr = log.date;
    try {
      final dt = DateTime.parse(log.date);
      dateStr = DateFormat('MMM d, yyyy').format(dt);
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.action,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (log.note != null && log.note!.isNotEmpty)
                  Text(
                    log.note!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            dateStr,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Camera Preview Screen ──────────────────────────────────────────
class _CameraScreen extends StatefulWidget {
  final CameraDescription camera;
  const _CameraScreen({required this.camera});

  @override
  State<_CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<_CameraScreen> {
  late CameraController _controller;
  late Future<void> _initFuture;
  bool _isTaking = false;

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _initFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_isTaking) return;
    setState(() => _isTaking = true);
    try {
      await _initFuture;
      final image = await _controller.takePicture();
      if (mounted) Navigator.of(context).pop(image.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to capture: $e')),
        );
        setState(() => _isTaking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Camera error: ${snapshot.error}',
                style: const TextStyle(color: Colors.white),
              ),
            );
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(_controller),
              // Overlay guide
              Positioned.fill(
                child: CustomPaint(
                  painter: _FramePainter(),
                ),
              ),
              // Top bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () =>
                              Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white, size: 28),
                        ),
                        const Spacer(),
                        Text(
                          'Point at a leaf',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
              ),
              // Capture button
              Positioned(
                bottom: 48,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: _isTaking ? null : _takePicture,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: _isTaking ? 64 : 72,
                      height: _isTaking ? 64 : 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: _isTaking
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: AppTheme.primaryColor),
                            )
                          : Icon(Icons.camera_rounded,
                              size: 32,
                              color: AppTheme.primaryColor),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    const margin = 60.0;
    const cornerLen = 24.0;
    final rect = Rect.fromLTRB(
        margin, margin, size.width - margin, size.height - margin);

    // Draw corner brackets
    final corners = [
      [Offset(rect.left, rect.top + cornerLen), rect.topLeft,
          Offset(rect.left + cornerLen, rect.top)],
      [Offset(rect.right - cornerLen, rect.top), rect.topRight,
          Offset(rect.right, rect.top + cornerLen)],
      [Offset(rect.right, rect.bottom - cornerLen), rect.bottomRight,
          Offset(rect.right - cornerLen, rect.bottom)],
      [Offset(rect.left + cornerLen, rect.bottom), rect.bottomLeft,
          Offset(rect.left, rect.bottom - cornerLen)],
    ];

    for (final pts in corners) {
      final path = Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
