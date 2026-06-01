import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../providers/sensor_provider.dart';

class SensorCard extends StatelessWidget {
  const SensorCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SensorProvider>(
      builder: (context, sensor, _) {
        return Container(
          decoration: AppTheme.gradientCardDecoration(
            [const Color(0xFF1B5E20), const Color(0xFF2E7D32)],
            AppTheme.borderRadius,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Farm Status',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: sensor.isConnected
                              ? const Color(0xFF69F0AE)
                              : const Color(0xFFFF5252),
                          boxShadow: sensor.isConnected
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF69F0AE)
                                        .withValues(alpha: 0.6),
                                    blurRadius: 6,
                                    spreadRadius: 2,
                                  )
                                ]
                              : [],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        sensor.isConnected ? 'Live' : 'Offline',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: sensor.isConnected
                              ? const Color(0xFF69F0AE)
                              : const Color(0xFFFF5252),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _SensorItem(
                    icon: Icons.thermostat_rounded,
                    label: 'Temp',
                    value: sensor.isConnected
                        ? '${sensor.temperature.toStringAsFixed(1)}°C'
                        : '--',
                    iconColor: const Color(0xFFFF8A65),
                  ),
                  _divider(),
                  _SensorItem(
                    icon: Icons.water_drop_rounded,
                    label: 'Humidity',
                    value: sensor.isConnected
                        ? '${sensor.humidity.toStringAsFixed(1)}%'
                        : '--',
                    iconColor: const Color(0xFF64B5F6),
                  ),
                  _divider(),
                  _SensorItem(
                    icon: Icons.wb_sunny_rounded,
                    label: 'Light',
                    value: sensor.isConnected
                        ? '${sensor.light.toStringAsFixed(0)} lux'
                        : '--',
                    iconColor: const Color(0xFFFFD54F),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _divider() => Container(
        height: 40,
        width: 1,
        color: Colors.white.withValues(alpha: 0.2),
      );
}

class _SensorItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  const _SensorItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
