import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

abstract final class Device {
  static const _channel = MethodChannel('org.maxtv/device');
  static bool tv = false;
  static bool pip = false;
  static final floating = ValueNotifier(false);
  static Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') floating.value = call.arguments == true;
    });
    try {
      final result = await _channel.invokeMapMethod<String, bool>('capabilities');
      tv = result?['tv'] ?? false;
      pip = result?['pip'] ?? false;
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  static Future<bool> enter() async {
    try {
      return await _channel.invokeMethod<bool>('enter') ?? false;
    } on PlatformException {
      return false;
    }
  }
}

/// Draw outside the focused control so opaque artwork cannot obscure focus.
class FocusFrame extends StatefulWidget {
  const FocusFrame({super.key, required this.child});
  final Widget child;
  @override
  State<FocusFrame> createState() => _FocusFrameState();
}

class _FocusFrameState extends State<FocusFrame> {
  final _manager = FocusManager.instance;
  Rect? _rect;
  @override
  void initState() {
    super.initState();
    _manager.addListener(_update);
    _manager.addHighlightModeListener(_highlight);
  }

  void _highlight(FocusHighlightMode mode) => _update();
  void _update() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final focus = _manager.primaryFocus;
      final target = focus?.context?.findRenderObject();
      Rect? next;
      if ((Device.tv || _manager.highlightMode == FocusHighlightMode.traditional) &&
          focus is! FocusScopeNode &&
          target is RenderBox &&
          target.attached &&
          target.hasSize) {
        final bounds = target.localToGlobal(Offset.zero) & target.size;
        if (bounds.isFinite && !bounds.isEmpty && bounds.size != MediaQuery.sizeOf(context)) {
          next = bounds.inflate(2);
        }
      }
      if (next != _rect) setState(() => _rect = next);
    });
  }

  @override
  void dispose() {
    _manager.removeListener(_update);
    _manager.removeHighlightModeListener(_highlight);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
    onNotification: (_) {
      _update();
      return false;
    },
    child: Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_rect != null)
          Positioned.fromRect(
            rect: _rect!,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(width: 3, color: context.colors.primary),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 3, blurStyle: BlurStyle.outer),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
