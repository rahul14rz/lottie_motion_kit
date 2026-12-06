import 'package:flutter/widgets.dart';

/// [context]'s box in the coordinate space where [navigator]'s routes paint.
///
/// Not global coordinates: a nested, offset or scaled navigator (split view,
/// side panel, device preview) would put the route in the wrong place.
Rect rectInNavigator(BuildContext context, NavigatorState navigator) {
  final box = context.findRenderObject()! as RenderBox;
  final space = navigator.overlay?.context.findRenderObject();
  return MatrixUtils.transformRect(box.getTransformTo(space), Offset.zero & box.size);
}
