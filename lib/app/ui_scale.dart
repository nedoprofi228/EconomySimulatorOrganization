import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/layout/breakpoints.dart';
import '../core/storage/save_storage.dart';

/// Контроллер адаптивного и ручного масштабирования интерфейса (для широких мониторов).
///
/// При режиме «Авто» (`manualScale == null`) до ширины 1480 px масштаб равен `1.0`,
/// а на Full HD / 2K / Ultrawide окнах плавно увеличивается до `1.35×`.
/// Также поддерживает ручной выбор пресета или горячие клавиши `Ctrl +` / `Ctrl −` / `Ctrl 0`.
class UiScaleController extends ChangeNotifier {
  UiScaleController({SaveStorage? saveStorage, double? initialManualScale})
    : _saveStorage = saveStorage,
      _manualScale = initialManualScale;

  static const List<double?> presets = [null, 1.0, 1.15, 1.25, 1.35, 1.5];
  static const double minManualScale = 0.90;
  static const double maxManualScale = 1.50;

  final SaveStorage? _saveStorage;
  double? _manualScale;
  Size _lastRawSize = const Size(1440, 900);
  bool _disposed = false;

  /// Зафиксированный пользователем масштаб (`null` означает режим «Авто»).
  double? get manualScale => _manualScale;

  bool get isAuto => _manualScale == null;

  /// Обновляет последний известный размер окна без уведомления слушателей.
  void recordWindowSize(Size rawSize) {
    _lastRawSize = rawSize;
  }

  double get currentEffectiveScale => effectiveScale(_lastRawSize);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Загружает сохранённую настройку масштаба из [SaveStorage].
  Future<void> load() async {
    final storage = _saveStorage;
    if (storage == null) return;
    final loaded = await storage.loadUiScale(useTimeout: false);
    if (_disposed) return;
    final sanitized = loaded?.clamp(minManualScale, maxManualScale);
    if (sanitized != _manualScale) {
      _manualScale = sanitized;
      notifyListeners();
    }
  }

  /// Устанавливает ручной масштаб (`null` — вернуть режим «Авто»).
  void setManualScale(double? scale) {
    final next = scale == null
        ? null
        : ((scale * 100).round() / 100.0).clamp(minManualScale, maxManualScale);
    if (next == _manualScale) return;
    _manualScale = next;
    notifyListeners();
    _saveStorage?.saveUiScale(_manualScale);
  }

  /// Увеличивает масштаб на 10% (от текущего эффективного значения на экране).
  void zoomIn([Size? rawSize]) {
    final base = _manualScale ?? computeAutoScale(rawSize ?? _lastRawSize);
    setManualScale(
      (base + 0.10).clamp(minManualScale, maxManualScale).toDouble(),
    );
  }

  /// Уменьшает масштаб на 10% (от текущего эффективного значения на экране).
  void zoomOut([Size? rawSize]) {
    final base = _manualScale ?? computeAutoScale(rawSize ?? _lastRawSize);
    setManualScale(
      (base - 0.10).clamp(minManualScale, maxManualScale).toDouble(),
    );
  }

  /// Сбрасывает масштаб в режим «Авто».
  void resetToAuto() => setManualScale(null);

  /// Автоматический коэффициент масштабирования от физического размера окна в dp.
  static double computeAutoScale(Size rawSize) {
    if (rawSize.width <= 1480.0 || rawSize.height < 760.0) {
      return 1.0;
    }
    final byWidth = 1.0 + ((rawSize.width - 1480.0) / 1080.0) * 0.35;
    final byHeight = math.max(1.0, (rawSize.height - 40.0) / 740.0);
    final raw = math.min(byWidth, byHeight).clamp(1.0, 1.35);
    return (raw * 100).round() / 100.0;
  }

  /// Итоговый масштаб с защитой от случайного сжатия ниже брейкпоинта ПК (`960 px`).
  double effectiveScale(Size rawSize) {
    final desired = _manualScale ?? computeAutoScale(rawSize);
    if (desired == 1.0 || rawSize.width <= 0 || rawSize.height <= 0) {
      return 1.0;
    }

    var clamped = desired.clamp(minManualScale, maxManualScale);
    if (rawSize.width >= kDesktopBreakpoint && clamped > 1.0) {
      final maxForDesktop =
          ((rawSize.width / kDesktopBreakpoint) * 1000).floor() / 1000.0;
      clamped = math.min(clamped, maxForDesktop);
    }
    if ((clamped - 1.0).abs() < 0.01) {
      return 1.0;
    }
    return clamped;
  }

  static String formatLabel(double? scale) {
    if (scale == null) return 'Авто';
    return '${(scale * 100).round()}%';
  }
}

/// Область доступа к [UiScaleController] из любого виджета приложения.
class UiScaleScope extends InheritedNotifier<UiScaleController> {
  const UiScaleScope({
    required UiScaleController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static UiScaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<UiScaleScope>();
    assert(scope != null, 'UiScaleScope not found in widget tree');
    return scope!.notifier!;
  }

  static UiScaleController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<UiScaleScope>()?.notifier;
  }
}

/// Пропорционально масштабирует корневой [child] (Navigator / Overlay / Dialogs)
/// без изменения [TextScaler] относительно уже отмасштабированной канвы.
Widget buildScaledAppViewport({
  required BuildContext context,
  required Widget child,
  required double scale,
}) {
  if ((scale - 1.0).abs() < 0.01) {
    return child;
  }

  final mq = MediaQuery.of(context);
  final scaledSize = Size(mq.size.width / scale, mq.size.height / scale);
  final scaledMq = mq.copyWith(
    size: scaledSize,
    padding: mq.padding / scale,
    viewPadding: mq.viewPadding / scale,
    viewInsets: mq.viewInsets / scale,
  );

  return MediaQuery(
    data: scaledMq,
    child: Align(
      alignment: Alignment.topLeft,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: scaledSize.width,
          height: scaledSize.height,
          child: child,
        ),
      ),
    ),
  );
}
