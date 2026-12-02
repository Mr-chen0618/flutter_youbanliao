import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_image.dart';

/// Figma 4039:14253 的会员标识，列表与本人资料共用。
class VipBadge extends StatelessWidget {
  const VipBadge({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'VIP会员',
    image: true,
    child: AppImage(
      src: 'assets/profile/profile_vip_badge.png',
      width: 41.613.w,
      height: 16.w,
      fit: BoxFit.contain,
    ),
  );
}
