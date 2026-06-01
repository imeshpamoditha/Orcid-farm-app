import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../models/plant_model.dart';
import '../models/daily_record_model.dart';

class PlantTile extends StatelessWidget {
  final PlantModel plant;
  final DailyRecordModel? latestRecord;
  final VoidCallback onTap;

  const PlantTile({
    super.key,
    required this.plant,
    required this.onTap,
    this.latestRecord,
  });

  String get _healthEmoji {
    if (latestRecord == null) return '⚪';
    final score = latestRecord!.healthScore;
    if (score >= 70) return '🟢';
    if (score >= 40) return '🟡';
    return '🔴';
  }

  Color get _statusColor {
    if (latestRecord == null) return AppTheme.textSecondary;
    final score = latestRecord!.healthScore;
    if (score >= 70) return AppTheme.successColor;
    if (score >= 40) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  String get _statusText {
    if (latestRecord == null) return 'No data yet';
    return latestRecord!.diseaseResult;
  }

  String get _lastDate {
    if (latestRecord == null) return 'Never scanned';
    try {
      final dt = DateTime.parse(latestRecord!.date);
      return DateFormat('MMM d').format(dt);
    } catch (_) {
      return latestRecord!.date;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.cardDecoration,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.secondaryColor.withValues(alpha: 0.4),
                        AppTheme.primaryColor.withValues(alpha: 0.2),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text('🌺', style: TextStyle(fontSize: 22)),
                  ),
                ),
                Text(_healthEmoji,
                    style: const TextStyle(fontSize: 20)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              plant.name,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _statusText,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _statusColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.access_time_rounded,
                    size: 12, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(
                  _lastDate,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
