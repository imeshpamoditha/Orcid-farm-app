import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../services/ai_service.dart';

class DiseaseResultCard extends StatelessWidget {
  final AiResult result;

  const DiseaseResultCard({super.key, required this.result});

  bool get _isNoLeaf {
    final lower = result.diseaseLabel.toLowerCase();
    return lower.contains('no leaf') || lower.contains('not a leaf') || lower.contains('retake');
  }

  Color get _bgColor {
    final lower = result.diseaseLabel.toLowerCase();
    if (lower.contains('healthy')) return const Color(0xFFE8F5E9);
    if (_isNoLeaf) return const Color(0xFFFFF8E1);
    return const Color(0xFFFFEBEE);
  }

  Color get _accentColor {
    final lower = result.diseaseLabel.toLowerCase();
    if (lower.contains('healthy')) return AppTheme.successColor;
    if (_isNoLeaf) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  IconData get _icon {
    final lower = result.diseaseLabel.toLowerCase();
    if (lower.contains('healthy')) return Icons.check_circle_rounded;
    if (_isNoLeaf) return Icons.image_not_supported_rounded;
    return Icons.warning_amber_rounded;
  }

  String get _title {
    final lower = result.diseaseLabel.toLowerCase();
    if (lower.contains('healthy')) return 'Plant is Healthy!';
    if (_isNoLeaf) return 'No Leaf Detected';
    return 'Disease Detected';
  }

  @override
  Widget build(BuildContext context) {
    final lower = result.diseaseLabel.toLowerCase();
    final isHealthy = lower.contains('healthy');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: _accentColor.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _accentColor.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: _accentColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _accentColor,
                      ),
                    ),
                    if (!isHealthy)
                      Text(
                        result.diseaseLabel,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: _accentColor.withValues(alpha: 0.8),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MetricChip(
            label: 'Health Score',
            value: result.healthScore.toStringAsFixed(0),
            color: _accentColor,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lightbulb_outline_rounded,
                        size: 16, color: Colors.amber[700]),
                    const SizedBox(width: 6),
                    Text(
                      'Treatment Advice',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber[700],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  result.treatment,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.amber[800],
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
