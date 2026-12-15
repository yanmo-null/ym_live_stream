import 'package:flutter/widgets.dart';

import 'controller/favorites_controller.dart';














class FavoritesScope extends StatefulWidget {
  final Widget child;

  const FavoritesScope({super.key, required this.child});

  @override
  State<FavoritesScope> createState() => _FavoritesScopeState();

  
  static FavoritesController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_FavoritesInherited>();
    assert(scope != null, 'FavoritesScope.of(context) 被调用，但上层没有 FavoritesScope');
    return scope!.notifier!;
  }

  
  static FavoritesController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_FavoritesInherited>();
    assert(scope != null, 'FavoritesScope.read(context) 被调用，但上层没有 FavoritesScope');
    return scope!.notifier!;
  }
}

class _FavoritesScopeState extends State<FavoritesScope> {
  late final FavoritesController _controller;

  @override
  void initState() {
    super.initState();
    
    
    _controller = FavoritesController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _FavoritesInherited(notifier: _controller, child: widget.child);
  }
}

class _FavoritesInherited extends InheritedNotifier<FavoritesController> {
  const _FavoritesInherited({required super.notifier, required super.child});
}
