import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Gives a screen a controller of its own, and draws the screen again after
/// each `update()`. The controller holds the data and the work, the screen only
/// shows it. It ends with the screen, so the same screen can be open twice.
mixin OwnsController<W extends StatefulWidget, C extends GetxController>
    on State<W> {
  late final C controller = createController();

  C createController();

  @override
  void initState() {
    super.initState();
    controller.onStart();
    controller.addListener(_redraw);
  }

  @override
  void dispose() {
    controller.removeListener(_redraw);
    controller.onDelete();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }
}
