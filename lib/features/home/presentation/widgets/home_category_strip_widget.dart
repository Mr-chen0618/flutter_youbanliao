import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../shared/widgets/gestures/app_tap_area.dart';
import '../../data/model/home_category_model.dart';
import '../constant/home_style_constant.dart';

/// 首页分类使用横排胶囊，点击仍按目录分类 ID 打开搭子列表。
class HomeCategoryStripWidget extends StatelessWidget {
  const HomeCategoryStripWidget({
    super.key,
    required this.categories,
    required this.onTap,
  });

  final List<HomeCategoryModel> categories;
  final ValueChanged<String> onTap;

  static const _preferredOrder = [
    'outdoors',
    'travel',
    'sports',
    'food',
    'study',
  ];

  @override
  Widget build(BuildContext context) {
    final byId = {for (final category in categories) category.id: category};
    final items = [
      for (final id in _preferredOrder) ?byId.remove(id),
      ...byId.values,
    ];
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
      child: SizedBox(
        height: 28.h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: items.length,
          separatorBuilder: (_, _) => SizedBox(width: 8.w),
          itemBuilder: (context, index) {
            final item = items[index];
            final label = item.id == 'study'
                ? '学习'
                : item.label.replaceFirst(RegExp(r'搭子$'), '');
            return Semantics(
              button: true,
              child: AppTapArea(
                onTap: () => onTap(item.id),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x40FFB638),
                    borderRadius: BorderRadius.circular(23.r),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    child: Row(
                      children: [
                        homeCategoryIcon(item.id, 20),
                        SizedBox(width: 4.w),
                        homeText(label, 12, color: const Color(0xFF666666)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
