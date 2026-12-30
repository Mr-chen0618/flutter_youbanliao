import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum PeerProfileSection {
  profile('资料'),
  activities('活动');

  const PeerProfileSection(this.label);
  final String label;
}

/// 他人主页签名下方的资料与活动切换。
class PeerProfileSectionTabs extends StatelessWidget {
  const PeerProfileSectionTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final PeerProfileSection selected;
  final ValueChanged<PeerProfileSection> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48.h,
    child: Row(
      children: [
        for (final section in PeerProfileSection.values)
          Semantics(
            selected: section == selected,
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(8.r),
              onTap: () {
                if (section != selected) onChanged(section);
              },
              child: SizedBox(
                width: 44.w,
                height: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      section.label,
                      style: TextStyle(
                        fontSize: section == selected ? 17.sp : 15.sp,
                        fontWeight: section == selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: section == selected
                            ? const Color(0xFF333333)
                            : const Color(0xFF999999),
                      ),
                    ),
                    if (section == selected)
                      Positioned(
                        bottom: 7.h,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC72C),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: SizedBox(width: 12.w, height: 3.h),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
