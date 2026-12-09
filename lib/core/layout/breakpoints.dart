import 'package:flutter/widgets.dart';

/// Минимальная ширина окна для включения десктопного интерфейса.
const double kDesktopBreakpoint = 960.0;

/// Минимальная ширина окна для полного (не сжатого) левого сайдбара.
const double kExpandedSidebarBreakpoint = 1180.0;

/// Возвращает `true`, если ширина окна соответствует десктопному режиму.
bool isDesktopLayout(BuildContext context) {
  return MediaQuery.sizeOf(context).width >= kDesktopBreakpoint;
}
