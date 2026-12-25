import 'package:flutter/material.dart';
import 'theme.dart';

class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = 12,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final v = _ctrl.value * 2 - 0.5;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(v - 1, 0),
              end: Alignment(v + 1, 0),
              colors: const [
                ClinicColors.secondaryBg,
                Color(0xFFF1F7F5),
                ClinicColors.secondaryBg,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Amazon-style skeleton placeholder for loading lists & charts
class HistorySkeletonLoader extends StatelessWidget {
  const HistorySkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ClinicColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 160, height: 16, radius: 8),
              SizedBox(height: 12),
              ShimmerBox(height: 130, radius: 12),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < 4; i++) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ClinicColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ClinicColors.border),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 140, height: 16, radius: 8),
                    SizedBox(height: 8),
                    ShimmerBox(width: 110, height: 12, radius: 6),
                  ],
                ),
                ShimmerBox(width: 36, height: 20, radius: 10),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Amazon-style skeleton placeholder for Welcome / Dashboard screen
class DashboardSkeletonLoader extends StatelessWidget {
  const DashboardSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ClinicColors.border),
          ),
          child: const Row(
            children: [
              ShimmerBox(width: 46, height: 46, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 190, height: 14, radius: 6),
                    SizedBox(height: 6),
                    ShimmerBox(height: 11, radius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ClinicColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 110, height: 20, radius: 10),
              SizedBox(height: 12),
              ShimmerBox(width: 240, height: 22, radius: 8),
              SizedBox(height: 8),
              ShimmerBox(height: 14, radius: 6),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: ShimmerBox(height: 92, radius: 16)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 92, radius: 16)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ClinicColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ClinicColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 130, height: 14, radius: 6),
              SizedBox(height: 10),
              ShimmerBox(height: 14, radius: 6),
              SizedBox(height: 14),
              ShimmerBox(height: 54, radius: 10),
            ],
          ),
        ),
      ],
    );
  }
}
