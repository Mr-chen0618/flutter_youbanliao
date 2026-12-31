import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../shared/widgets/gestures/app_tap_area.dart';
import '../constant/home_assets_constant.dart';
import '../constant/home_style_constant.dart';
import '../enum/home_feed_kind_enum.dart';

/// The active marker slides between fixed tab positions.
class HomeFeedSwitchWidget extends StatelessWidget {
  const HomeFeedSwitchWidget({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final HomeFeedKindEnum selected;
  final ValueChanged<HomeFeedKindEnum> onChanged;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final labelDuration = Duration(milliseconds: reducedMotion ? 90 : 200);
    final textScale = MediaQuery.textScalerOf(context);
    final slotWidth = 18.w + textScale.scale(17.sp) * 2;
    return SizedBox(
      height: 48.h,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            Row(
              children: [
                for (final kind in HomeFeedKindEnum.values)
                  Semantics(
                    selected: selected == kind,
                    button: true,
                    child: AppTapArea(
                      enableThrottle: false,
                      onTap: () => onChanged(kind),
                      child: SizedBox(
                        width: slotWidth,
                        height: double.infinity,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: AnimatedDefaultTextStyle(
                            duration: labelDuration,
                            curve: Curves.easeOutCubic,
                            style: TextStyle(
                              color: selected == kind ? homeInk : homeMuted,
                              fontSize: (selected == kind ? 17 : 15).sp,
                              fontWeight: selected == kind
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                            child: Text(kind.label, maxLines: 1),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AnimatedPositionedDirectional(
              duration: reducedMotion ? Duration.zero : labelDuration,
              curve: Curves.easeOutCubic,
              start:
                  selected.index * slotWidth + textScale.scale(17.sp) * 2 - 8.w,
              top: 12.h,
              child: IgnorePointer(
                child: homeAsset(HomeAssets.feedSelectedIcon, 19),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
