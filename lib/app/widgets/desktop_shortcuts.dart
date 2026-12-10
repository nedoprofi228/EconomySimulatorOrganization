import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/simulation/bloc/simulation_bloc.dart';
import '../ui_scale.dart';
import 'top_command_bar.dart';

/// Глобальные горячие клавиши ПК-версии:
/// - `Space`: пауза / продолжить
/// - `1`–`5`: скорости `×1 / ×4 / ×8 / ×32 / ×64`
/// - `.` или `N`: шаг ровно `+1 день`
/// - `E`: до следующего события
/// - `M`: до конца месяца
/// - `Ctrl+S`: быстрое сохранение
/// - `Ctrl++` / `Ctrl+-` / `Ctrl+0`: масштаб интерфейса (+10% / −10% / Авто)
///
/// Не перехватывают ввод, если фокус находится в текстовом поле [EditableText].
class DesktopShortcuts extends StatefulWidget {
  const DesktopShortcuts({required this.child, super.key});

  final Widget child;

  @override
  State<DesktopShortcuts> createState() => _DesktopShortcutsState();
}

class _DesktopShortcutsState extends State<DesktopShortcuts> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _isTextInputFocused() {
    final primary = FocusManager.instance.primaryFocus;
    final ctx = primary?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted) return false;
    if (event is! KeyDownEvent) return false;
    // Не срабатываем поверх открытых диалогов или полноэкранных оверлеев
    if (ModalRoute.of(context)?.isCurrent != true) return false;

    final hardware = HardwareKeyboard.instance;
    final key = event.logicalKey;
    final hasModifier = hardware.isControlPressed || hardware.isMetaPressed;

    // Ctrl+S / Cmd+S — быстрое сохранение даже из большинства контекстов
    if (key == LogicalKeyboardKey.keyS &&
        hasModifier &&
        !hardware.isAltPressed) {
      performDesktopQuickSave(context);
      return true;
    }

    // Ctrl++ / Ctrl+= / Ctrl+- / Ctrl+0 — масштабирование интерфейса
    if (hasModifier && !hardware.isAltPressed && !_isTextInputFocused()) {
      final scaleCtrl = UiScaleScope.maybeOf(context);
      if (scaleCtrl != null) {
        if (key == LogicalKeyboardKey.equal ||
            key == LogicalKeyboardKey.add ||
            key == LogicalKeyboardKey.numpadAdd) {
          scaleCtrl.zoomIn();
          return true;
        }
        if (key == LogicalKeyboardKey.minus ||
            key == LogicalKeyboardKey.numpadSubtract) {
          scaleCtrl.zoomOut();
          return true;
        }
        if (key == LogicalKeyboardKey.digit0 ||
            key == LogicalKeyboardKey.numpad0) {
          scaleCtrl.resetToAuto();
          return true;
        }
      }
    }

    // При фокусе в текстовом поле не перехватываем обычные клавиши
    if (_isTextInputFocused()) return false;
    if (hardware.isControlPressed ||
        hardware.isMetaPressed ||
        hardware.isAltPressed) {
      return false;
    }

    final bloc = context.read<SimulationBloc>();
    final state = bloc.state;
    final view = state.view;
    if (view == null) return false;

    final isBlocked =
        state.status == SimulationStatus.awaitingDecision ||
        state.status == SimulationStatus.collapsed ||
        view.activeEvent != null;
    if (isBlocked) return false;

    if (key == LogicalKeyboardKey.space) {
      bloc.add(const PauseToggled());
      return true;
    }
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      bloc.add(const SpeedChanged(1));
      return true;
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      bloc.add(const SpeedChanged(4));
      return true;
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      bloc.add(const SpeedChanged(8));
      return true;
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      bloc.add(const SpeedChanged(32));
      return true;
    }
    if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      bloc.add(const SpeedChanged(64));
      return true;
    }
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal ||
        key == LogicalKeyboardKey.keyN) {
      bloc.add(const StepOneDayRequested());
      return true;
    }
    if (key == LogicalKeyboardKey.keyE) {
      bloc.add(const RunToNextEventRequested());
      return true;
    }
    if (key == LogicalKeyboardKey.keyM) {
      bloc.add(const RunToMonthEndRequested());
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
