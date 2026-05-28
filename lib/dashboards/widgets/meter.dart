import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

class RiskGauge extends StatelessWidget {
  final double gaugeValue; // 0..100
  final String? riskLevel; // low/medium/high
  final double confidencePercent;

  const RiskGauge({
    super.key,
    required this.gaugeValue,
    this.riskLevel,
    required this.confidencePercent,
  });

  Color _riskColor() {
    switch ((riskLevel ?? "").toLowerCase()) {
      case "low":
        return const Color(0xFF22C55E);
      case "medium":
        return const Color(0xFFF59E0B);
      case "high":
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }

  String _label() {
    switch ((riskLevel ?? "").toLowerCase()) {
      case "low":
        return "Low Risk";
      case "medium":
        return "Medium Risk";
      case "high":
        return "High Risk";
      default:
        return "Unknown";
    }
  }

  @override
  Widget build(BuildContext context) {
    final double v = gaugeValue.clamp(0.0, 100.0);
    final Color color = _riskColor();

    return Column(
      children: [
        Expanded(
          child: SfRadialGauge(
            axes: [
              RadialAxis(
                minimum: 0,
                maximum: 100,
                showTicks: false,
                showLabels: false,
                axisLineStyle: const AxisLineStyle(
                  thickness: 0.18,
                  thicknessUnit: GaugeSizeUnit.factor,
                ),
                ranges: [
                  GaugeRange(
                    startValue: 0,
                    endValue: 33,
                    color: Colors.green,
                    startWidth: 0.18,
                    endWidth: 0.18,
                    sizeUnit: GaugeSizeUnit.factor,
                  ),
                  GaugeRange(
                    startValue: 33,
                    endValue: 66,
                    color: Colors.orange,
                    startWidth: 0.18,
                    endWidth: 0.18,
                    sizeUnit: GaugeSizeUnit.factor,
                  ),
                  GaugeRange(
                    startValue: 66,
                    endValue: 100,
                    color: Colors.red,
                    startWidth: 0.18,
                    endWidth: 0.18,
                    sizeUnit: GaugeSizeUnit.factor,
                  ),
                ],
                pointers: [
                  NeedlePointer(
                    value: v,
                    needleLength: 0.78,
                    needleStartWidth: 1.5,
                    needleEndWidth: 7,
                    needleColor: color,
                    tailStyle: TailStyle(
                      width: 7,
                      length: 0.16,
                      color: color.withOpacity(0.75),
                    ),
                    knobStyle: KnobStyle(
                      knobRadius: 0.085,
                      color: color,
                      borderColor: Colors.white,
                      borderWidth: 0.04,
                    ),
                    enableAnimation: true,
                    animationDuration: 1000,
                    animationType: AnimationType.ease,
                  ),
                ],
                annotations: const [
                  GaugeAnnotation(
                    positionFactor: 1.15,
                    angle: 90,
                    widget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Low',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 34),
                        Text(
                          'Medium',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 34),
                        Text(
                          'High',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _label(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Chance of ASD: ${confidencePercent.toStringAsFixed(1)}%",
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}