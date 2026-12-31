import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../app/navigation/route_names.dart';
import '../../../../shared/widgets/gestures/press_feedback.dart';
import '../../../../shared/widgets/images/detail_cover_hero.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../shared/widgets/gestures/app_tap_area.dart';
import '../../../../shared/widgets/images/app_image.dart';
import '../../../../shared/widgets/images/vip_badge.dart';
import '../../data/model/home_model.dart';
import '../constant/home_assets_constant.dart';
import '../constant/home_style_constant.dart';

/// 推荐与新人使用带独立相册缩略图的横排卡片。
class HomeDiscoveryRowCard extends StatelessWidget {
  const HomeDiscoveryRowCard({
    super.key,
    required this.person,
    required this.onProfile,
    required this.onGreeting,
  });

  final HomeCompanionModel person;
  final VoidCallback onProfile;
  final VoidCallback onGreeting;

  @override
  Widget build(BuildContext context) => AppTapArea(
    onTap: onProfile,
    child: Container(
      constraints: BoxConstraints(minHeight: 120.w),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F1F1), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetailCoverHero(
            tag: person.avatar.isEmpty
                ? null
                : RouteNames.userDetail(person.id),
            child: AppImage(
              src: person.avatar,
              width: 72.w,
              height: 93.w,
              radius: 8.r,
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PersonName(person: person),
                SizedBox(height: 5.w),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F9F9),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 3.w,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _RowPersonDetails(person: person),
                    ),
                  ),
                ),
                SizedBox(height: 5.w),
                _PhotoStrip(photos: person.photos),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _GreetingButton(onTap: onGreeting),
              if (person.isOnline) ...[
                SizedBox(height: 8.w),
                const _OnlineIndicator(label: '当前在线'),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

/// 新人用头像作为双列大图，资料和操作置于底部渐变上。
class HomeDiscoveryGridCard extends StatelessWidget {
  const HomeDiscoveryGridCard({
    super.key,
    required this.person,
    required this.onProfile,
    required this.onGreeting,
  });

  final HomeCompanionModel person;
  final VoidCallback onProfile;
  final VoidCallback onGreeting;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16.r),
    child: AppTapArea(
      onTap: onProfile,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF111111)),
          DetailCoverHero(
            tag: person.avatar.isEmpty
                ? null
                : RouteNames.userDetail(person.id),
            child: AppImage(src: person.avatar, fit: BoxFit.cover),
          ),
          if (person.isOnline)
            Positioned(
              left: 8.w,
              top: 8.w,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8.r, sigmaY: 8.r),
                  child: ColoredBox(
                    color: const Color(0x70181714),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.w,
                      ),
                      child: const _OnlineIndicator(label: '在线', onPhoto: true),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(8.w, 12.w, 8.w, 9.w),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PersonName(person: person, onPhoto: true),
                  SizedBox(height: 4.w),
                  homeText(_personDetails(person), 12, color: Colors.white),
                  SizedBox(height: 8.w),
                  Center(
                    child: _GreetingButton(onTap: onGreeting, large: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PersonName extends StatelessWidget {
  const _PersonName({required this.person, this.onPhoto = false});

  final HomeCompanionModel person;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: homeText(
          person.name,
          onPhoto ? 18 : 16,
          color: onPhoto
              ? Colors.white
              : person.isVip
              ? const Color(0xFFE37928)
              : homeInk,
          weight: onPhoto ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      if (person.isVip) ...[SizedBox(width: 4.w), const VipBadge()],
      if (person.isVerified) ...[
        SizedBox(width: (onPhoto ? 2 : 4).w),
        Semantics(
          label: '已认证',
          excludeSemantics: true,
          child: onPhoto
              ? homeAsset(HomeAssets.gridVerifiedIcon, 18)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    homeAsset(HomeAssets.companionVerifiedIcon, 16),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2F0FF),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3.w),
                        child: homeText(
                          '已认证',
                          9,
                          color: const Color(0xFF3798FF),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    ],
  );
}

String _personDetails(HomeCompanionModel person) => [
  if (person.age > 0) '${person.age}岁',
  if (person.heightCm > 0) '${person.heightCm}cm',
  if (person.weightKg > 0) '${person.weightKg}kg',
  if (person.city.isNotEmpty) person.city,
].join('｜');

class _RowPersonDetails extends StatelessWidget {
  const _RowPersonDetails({required this.person});

  final HomeCompanionModel person;

  @override
  Widget build(BuildContext context) {
    final gender = person.gender;
    final isMale = gender == '男' || gender == '男性';
    final isFemale = gender == '女' || gender == '女性';
    final genderColor = isMale
        ? const Color(0xFF1C6CFF)
        : const Color(0xFFFF38A6);
    final age = person.age > 0 ? '${person.age}岁' : '';
    final details = _personDetails(person);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isMale || isFemale) ...[
          Icon(
            isMale ? Icons.male : Icons.female,
            size: 14.r,
            color: genderColor,
          ),
          SizedBox(width: 2.w),
        ],
        Text.rich(
          TextSpan(
            style: TextStyle(color: const Color(0xFF666666), fontSize: 11.sp),
            children: [
              TextSpan(
                text: age,
                style: TextStyle(
                  color: isMale || isFemale ? genderColor : null,
                ),
              ),
              TextSpan(text: details.substring(age.length)),
            ],
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos});

  final List<String> photos;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final previews = photos.take(3).toList();
        final gap = 4.w;
        final available = constraints.maxWidth - (previews.length - 1) * gap;
        final size = (available / previews.length).clamp(0.0, 40.w).toDouble();
        return Row(
          spacing: gap,
          children: [
            for (final photo in previews)
              AppTapArea(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    child: AppImage(src: photo, fit: BoxFit.contain),
                  ),
                ),
                child: AppImage(
                  src: photo,
                  width: size,
                  height: size,
                  radius: 8.r,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OnlineIndicator extends StatelessWidget {
  const _OnlineIndicator({required this.label, this.onPhoto = false});

  final String label;
  final bool onPhoto;
  static const _green = Color(0xFF00CDA0);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8.r,
        height: 8.r,
        decoration: const BoxDecoration(color: _green, shape: BoxShape.circle),
      ),
      SizedBox(width: (onPhoto ? 2 : 5).w),
      homeText(
        label,
        onPhoto ? 11 : 10,
        color: onPhoto ? Colors.white : _green,
      ),
    ],
  );
}

class _GreetingButton extends StatelessWidget {
  const _GreetingButton({required this.onTap, this.large = false});

  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: PressFeedback(
      child: AppTapArea(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(
            minWidth: (large ? 112 : 69).w,
            minHeight: (large ? 33 : 26).w,
          ),
          padding: EdgeInsets.symmetric(horizontal: (large ? 10 : 6).w),
          decoration: BoxDecoration(
            color: const Color(0xFFFFDA48),
            borderRadius: BorderRadius.circular(30.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              homeAsset(HomeAssets.greetingIcon, large ? 20 : 15),
              SizedBox(width: (large ? 5 : 3).w),
              homeText(
                '打招呼',
                large ? 14 : 11,
                color: const Color(0xFF1E1C16),
                weight: FontWeight.w600,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
