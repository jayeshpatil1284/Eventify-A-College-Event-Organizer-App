import 'package:shimmer/shimmer.dart';
import 'package:flutter/material.dart';

class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 16.0, width: 200.0, color: Colors.white),
                const SizedBox(height: 8),
                Container(height: 16.0, width: double.infinity, color: Colors.white),
                const SizedBox(height: 8),
                Container(height: 16.0, width: double.infinity, color: Colors.white),
              ],
            ),
          ),
        );
      },
    );
  }
}
