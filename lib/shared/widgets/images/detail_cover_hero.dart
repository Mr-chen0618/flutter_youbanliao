import 'package:flutter/material.dart';

/// The visible card image lets a detail route paint its Hero on the first frame.
typedef DetailCoverArguments = ({String id, String image});

/// Preserves the platform page transition and adds a shared photo to it.
class DetailCoverHero extends StatelessWidget {
  const DetailCoverHero({super.key, required this.tag, required this.child});

  final String? tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final heroTag = tag;
    if (heroTag == null || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return Hero(tag: heroTag, transitionOnUserGestures: true, child: child);
  }
}
