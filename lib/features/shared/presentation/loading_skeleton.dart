import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/widgets/animations/shimmer.dart';
import 'package:flutter/material.dart';

/// Shimmering outline of a card followed by list rows.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppInsets.allMd,
        children: [
          AppShimmer.box(
            width: double.infinity,
            height: 140,
            borderRadius: AppRadius.xl,
          ),
          Gap.v24,
          for (var i = 0; i < 4; i++) ...[
            Row(
              children: [
                AppShimmer.circle(size: 40),
                Gap.h16,
                Expanded(
                  child: AppShimmer.box(width: double.infinity, height: 20),
                ),
              ],
            ),
            Gap.v24,
          ],
        ],
      ),
    );
  }
}
