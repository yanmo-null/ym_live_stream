import 'package:flutter/widgets.dart';

import 'controller/settings_controller.dart';













class SettingsScope extends StatefulWidget {
  final Widget child;

  const SettingsScope({super.key, required this.child});

  @override
  State<SettingsScope> createState() => _SettingsScopeState();

  
  
  
  
  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SettingsInherited>();
    assert(scope != null, 'SettingsScope.of(context) 被调用，但上层没有 SettingsScope');
    return scope!.notifier!;
  }

  
  static SettingsController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_SettingsInherited>();
    assert(scope != null, 'SettingsScope.read(context) 被调用，但上层没有 SettingsScope');
    return scope!.notifier!;
  }
}

class _SettingsScopeState extends State<SettingsScope> {
  late final SettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SettingsController()..init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsInherited(notifier: _controller, child: widget.child);
  }
}

class _SettingsInherited extends InheritedNotifier<SettingsController> {
  const _SettingsInherited({required super.notifier, required super.child});
}
