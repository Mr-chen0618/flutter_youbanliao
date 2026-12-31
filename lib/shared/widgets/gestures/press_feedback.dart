import 'package:flutter/material.dart';

/// Adds press feedback without taking over the child's tap gesture or semantics.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  int? _pointer;

  void _release(PointerEvent event) {
    if (event.pointer == _pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pointer != null && widget.enabled;
    return Listener(
      onPointerDown: (event) {
        if (widget.enabled && _pointer == null) {
          setState(() => _pointer = event.pointer);
        }
      },
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedScale(
        scale: pressed && !MediaQuery.disableAnimationsOf(context) ? .96 : 1,
        duration: Duration(milliseconds: pressed ? 100 : 150),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Keeps the button in place while its confirmed state changes.
class ActionMotionLabel extends StatelessWidget {
  const ActionMotionLabel(this.label, {super.key, this.textStyle});

  final String label;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 160,
    ),
    child: Text(
      label,
      key: ValueKey(label),
      maxLines: 1,
      textAlign: TextAlign.center,
      style: textStyle,
    ),
  );
}
