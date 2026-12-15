import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/permission/permission_handler.dart';
import '../../../../shared/widgets/feedback/app_toast.dart';
import '../../../../shared/widgets/images/app_image.dart';
import '../providers/growth_provider.dart';

class RealPersonPage extends ConsumerStatefulWidget {
  const RealPersonPage({super.key});
  @override
  ConsumerState<RealPersonPage> createState() => _RealPersonState();
}

class _RealPersonState extends ConsumerState<RealPersonPage>
    with WidgetsBindingObserver {
  CameraController? _camera;
  Future<void>? _cameraDisposal;
  bool _busy = false;
  bool _permissionDenied = false;
  bool _inBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _inBackground = false;
      if (_permissionDenied) setState(() => _permissionDenied = false);
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        (state == AppLifecycleState.inactive &&
            _camera?.value.isInitialized == true)) {
      _inBackground = true;
      _stopCamera();
      setState(() {});
    }
  }

  void _stopCamera() {
    final camera = _camera;
    _camera = null;
    if (camera != null) {
      _cameraDisposal = camera.dispose().catchError((Object error) {
        debugPrint('Failed to release selfie camera: $error');
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCamera();
    super.dispose();
  }

  Future<void> _startCamera() async {
    setState(() {
      _busy = true;
      _permissionDenied = false;
    });
    try {
      await _cameraDisposal;
      final cameras = await availableCameras();
      if (!mounted || _inBackground) return;
      final front = cameras
          .where((camera) => camera.lensDirection == CameraLensDirection.front)
          .firstOrNull;
      if (front == null) {
        AppToast.show('未检测到前置相机');
        return;
      }
      final camera = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _camera = camera;
      await camera.initialize();
    } on CameraException catch (error) {
      _stopCamera();
      if (!mounted || _inBackground) return;
      _permissionDenied = const {
        'CameraAccessDenied',
        'CameraAccessDeniedWithoutPrompt',
      }.contains(error.code);
      AppToast.show(
        _permissionDenied
            ? '请在系统设置中开启相机权限'
            : error.code == 'CameraAccessRestricted'
            ? '此设备限制了相机访问'
            : '无法开启前置相机，请重试',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _capture(CameraController camera) async {
    final repo = ref.read(growthRepositoryProvider);
    setState(() => _busy = true);
    try {
      final photo = File((await camera.takePicture()).path);
      bool? confirmed;
      try {
        if (mounted &&
            _camera == camera &&
            ref.read(growthRepositoryProvider) == repo) {
          setState(_stopCamera);
          confirmed = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: const Text('确认提交自拍'),
              content: AppImage(
                file: photo,
                width: 230,
                height: 280,
                fit: BoxFit.contain,
                borderRadius: BorderRadius.circular(12),
                errorWidget: const Text('无法加载自拍，请重新拍照'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('重新拍照'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('确认提审'),
                ),
              ],
            ),
          );
        }
      } finally {
        try {
          await FileImage(photo).evict();
          await photo.delete();
        } on FileSystemException {
          if (mounted) AppToast.show('自拍临时文件清理失败，请重试');
          confirmed = null;
        }
      }
      if (!mounted || ref.read(growthRepositoryProvider) != repo) return;
      if (confirmed != true) {
        if (confirmed == false && !_inBackground) await _startCamera();
        return;
      }
      await repo.submitRealPerson();
      if (mounted) ref.invalidate(growthProvider);
    } on CameraException {
      if (mounted && !_inBackground) AppToast.show('自拍失败，请重试');
    } catch (_) {
      if (mounted) AppToast.show('保存审核状态失败，请重试');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final growth = ref.watch(growthProvider);
    final pending = growth.value?.realPerson == true;
    final camera = _camera;
    final previewing = !pending && camera != null && camera.value.isInitialized;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F6F6),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('真人认证', style: TextStyle(fontSize: 16)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              children: [
                const Row(
                  children: [
                    Text(
                      '●',
                      style: TextStyle(color: Color(0xFFFFCF45), fontSize: 8),
                    ),
                    SizedBox(width: 8),
                    Text('实时拍照认证', style: TextStyle(fontSize: 12)),
                    SizedBox(width: 8),
                    Expanded(child: Divider()),
                    SizedBox(width: 8),
                    Text(
                      '1 / 1',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 345,
                    child: previewing
                        ? LayoutBuilder(
                            builder: (context, constraints) => Stack(
                              fit: StackFit.expand,
                              children: [
                                FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width:
                                        constraints.maxHeight /
                                        camera.value.aspectRatio,
                                    height: constraints.maxHeight,
                                    child: CameraPreview(camera),
                                  ),
                                ),
                                const Center(
                                  child: SizedBox(
                                    width: 180,
                                    height: 230,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.all(
                                          Radius.elliptical(90, 115),
                                        ),
                                        border: Border.fromBorderSide(
                                          BorderSide(
                                            color: Colors.white70,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Text(
                                      '正对镜头，保持自然表情',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        shadows: [Shadow(blurRadius: 5)],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ColoredBox(
                            color: const Color(0xFFEFEFEF),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  pending
                                      ? Icons.no_photography_outlined
                                      : Icons.camera_alt_outlined,
                                  color: Colors.black54,
                                  size: 36,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  pending ? '拍摄已结束' : '相机未开启',
                                  style: const TextStyle(color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _tip('01', '五官清晰可见', '摘下口罩、帽子和墨镜'),
                      const SizedBox(height: 10),
                      _tip('02', '光线均匀充足', '避免逆光或背景过暗'),
                      const SizedBox(height: 10),
                      _tip('03', '本人实时拍摄', '请勿使用照片或视频翻拍'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '自拍完成后将记录本地待审核状态',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFCF45),
                    foregroundColor: const Color(0xFF2E2E2E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: pending || _busy || growth.isLoading
                      ? null
                      : growth.hasError
                      ? () => ref.invalidate(growthProvider)
                      : previewing
                      ? () => _capture(camera)
                      : _permissionDenied
                      ? PermissionHandler.instance.openSystemSettings
                      : _startCamera,
                  child: Text(
                    pending
                        ? '待审核'
                        : growth.isLoading
                        ? '加载中…'
                        : growth.hasError
                        ? '重新加载'
                        : _busy
                        ? (previewing ? '拍摄中…' : '处理中…')
                        : previewing
                        ? '拍照认证'
                        : _permissionDenied
                        ? '前往设置'
                        : '开启相机',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tip(String number, String title, String subtitle) => Row(
    children: [
      CircleAvatar(
        radius: 13,
        backgroundColor: const Color(0xFFFFFBEC),
        child: Text(
          number,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF2E2E2E),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    ],
  );
}
