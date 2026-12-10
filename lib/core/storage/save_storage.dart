import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Модель данных полного сохранения симуляции (ARCHITECTURE.md §5).
class SimulationSave {
  /// Версия формата сохранения для миграций.
  final int formatVersion;

  /// Идентификатор пресета предприятия (например, 'bakery_default').
  final String presetId;

  /// Сид генератора случайных чисел симуляции.
  final int seed;

  /// Реальная временная метка создания сохранения (ISO-8601).
  final String createdAt;

  /// Виртуальная дата предприятия на момент сохранения.
  final String virtualDate;

  /// Текущая скорость симуляции (1..64).
  final int speed;

  /// Полное сериализованное состояние симуляции [Simulation.toJson].
  final Map<String, dynamic> state;

  /// Журнал принятых решений: список пар {dayIndex, decision}.
  final List<Map<String, dynamic>> decisions;

  /// Снимки на 1-е число каждого месяца для возможности «повторить с месяца».
  final List<Map<String, dynamic>> monthlySnapshots;

  /// Активное ожидающее решение событие (если сохранено в момент паузы на событии).
  final Map<String, dynamic>? pendingEvent;

  /// Пользовательское или стандартное название сохранения (например, 'Пекарня «Успех»' или 'До повышения цен').
  final String? title;

  /// Идентификатор учебного кейса, если симуляция запущена в режиме кейса.
  final String? activeCaseId;

  const SimulationSave({
    this.formatVersion = 1,
    required this.presetId,
    required this.seed,
    required this.createdAt,
    required this.virtualDate,
    required this.speed,
    required this.state,
    this.decisions = const [],
    this.monthlySnapshots = const [],
    this.pendingEvent,
    this.title,
    this.activeCaseId,
  });

  Map<String, dynamic> toJson() => {
    'formatVersion': formatVersion,
    'presetId': presetId,
    'seed': seed,
    'createdAt': createdAt,
    'virtualDate': virtualDate,
    'speed': speed,
    'state': state,
    'decisions': decisions,
    'monthlySnapshots': monthlySnapshots,
    if (pendingEvent != null) 'pendingEvent': pendingEvent,
    if (title != null) 'title': title,
    if (activeCaseId != null) 'activeCaseId': activeCaseId,
  };

  factory SimulationSave.fromJson(Map<String, dynamic> json) {
    return SimulationSave(
      formatVersion: json['formatVersion'] as int? ?? 1,
      presetId: json['presetId'] as String? ?? 'bakery_default',
      seed: json['seed'] as int? ?? 42,
      createdAt: json['createdAt'] as String? ?? '',
      virtualDate: json['virtualDate'] as String? ?? '',
      speed: json['speed'] as int? ?? 1,
      state: json['state'] as Map<String, dynamic>? ?? const {},
      decisions: (json['decisions'] as List<dynamic>? ?? const [])
          .map((d) => d as Map<String, dynamic>)
          .toList(),
      monthlySnapshots: (json['monthlySnapshots'] as List<dynamic>? ?? const [])
          .map((s) => s as Map<String, dynamic>)
          .toList(),
      pendingEvent: json['pendingEvent'] as Map<String, dynamic>?,
      title: json['title'] as String?,
      activeCaseId: json['activeCaseId'] as String?,
    );
  }
}

/// Хранилище сохранений, настроек и прогресса книги (ARCHITECTURE.md §3, §4).
class SaveStorage {
  final String? _customDirectoryPath;
  final Map<String, String> _inMemoryStore;
  final bool _useInMemoryOnly;

  SaveStorage({
    String? customDirectoryPath,
    Map<String, String>? initialMemory,
    bool useInMemoryOnly = false,
  }) : _customDirectoryPath = customDirectoryPath,
       _inMemoryStore = initialMemory != null ? Map.from(initialMemory) : {},
       _useInMemoryOnly = useInMemoryOnly;

  /// Стандартный слот для автосохранения.
  static const String autosaveSlot = 'autosave';

  Future<Directory?> _getDirectory({bool useTimeout = true}) async {
    if (_useInMemoryOnly) return null;
    if (_customDirectoryPath != null) {
      final dir = Directory(_customDirectoryPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    try {
      final appDirFuture = getApplicationDocumentsDirectory();
      final appDir = useTimeout
          ? await appDirFuture.timeout(const Duration(milliseconds: 500))
          : await appDirFuture;
      final savesDir = Directory('${appDir.path}/saves');
      if (!await savesDir.exists()) {
        await savesDir.create(recursive: true);
      }
      return savesDir;
    } catch (_) {
      // Fallback на in-memory при отсутствии платформенных каналов (в тестах)
      return null;
    }
  }

  /// Сохраняет состояние игры в указанный слот.
  Future<void> saveGame(String slot, SimulationSave save) async {
    final jsonStr = jsonEncode(save.toJson());
    _inMemoryStore['save_$slot'] = jsonStr;

    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/save_$slot.json');
      await file.writeAsString(jsonStr);
    }
  }

  /// Загружает состояние игры из слота. Возвращает null, если слот пуст.
  Future<SimulationSave?> loadGame(String slot) async {
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/save_$slot.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        final map = jsonDecode(content) as Map<String, dynamic>;
        return SimulationSave.fromJson(map);
      }
    }

    final inMem = _inMemoryStore['save_$slot'];
    if (inMem != null) {
      final map = jsonDecode(inMem) as Map<String, dynamic>;
      return SimulationSave.fromJson(map);
    }

    return null;
  }

  /// Проверяет наличие сохранения в слоте.
  Future<bool> hasSave(String slot) async {
    if (_inMemoryStore.containsKey('save_$slot')) return true;
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/save_$slot.json');
      return file.exists();
    }
    return false;
  }

  /// Удаляет сохранение из слота.
  Future<void> deleteSave(String slot) async {
    _inMemoryStore.remove('save_$slot');
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/save_$slot.json');
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  /// Удаляет все сохранённые игры (автосохранение и все ручные слоты).
  Future<void> deleteAllSaves() async {
    final slots = await listSlots();
    for (final slot in slots) {
      await deleteSave(slot);
    }
    _inMemoryStore.removeWhere((key, _) => key.startsWith('save_'));
  }

  /// Возвращает список имён слотов, в которых имеются сохранения.
  Future<List<String>> listSlots() async {
    final slots = <String>{};
    for (final k in _inMemoryStore.keys) {
      if (k.startsWith('save_')) {
        slots.add(k.substring(5));
      }
    }

    final dir = await _getDirectory();
    if (dir != null && await dir.exists()) {
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.json')) {
          final filename = entity.uri.pathSegments.last;
          if (filename.startsWith('save_')) {
            final slot = filename.substring(5, filename.length - 5);
            slots.add(slot);
          }
        }
      }
    }

    return slots.toList()..sort();
  }

  /// Возвращает все сохранения с их слотами: `Map<slot, SimulationSave>`.
  Future<Map<String, SimulationSave>> getAllSaves() async {
    final slots = await listSlots();
    final result = <String, SimulationSave>{};
    for (final slot in slots) {
      final save = await loadGame(slot);
      if (save != null) {
        result[slot] = save;
      }
    }
    return result;
  }

  /// Сохраняет глобальные настройки приложения.
  Future<void> saveSettings(Map<String, dynamic> settingsJson) async {
    final jsonStr = jsonEncode(settingsJson);
    _inMemoryStore['app_settings'] = jsonStr;

    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/app_settings.json');
      await file.writeAsString(jsonStr);
    }
  }

  /// Загружает глобальные настройки приложения.
  Future<Map<String, dynamic>?> loadSettings() async {
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/app_settings.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        return jsonDecode(content) as Map<String, dynamic>;
      }
    }
    final inMem = _inMemoryStore['app_settings'];
    if (inMem != null) {
      return jsonDecode(inMem) as Map<String, dynamic>;
    }
    return null;
  }

  /// Сохраняет прогресс книги (прочитанные уроки, закладки, тесты).
  Future<void> saveBookProgress(Map<String, dynamic> progressJson) async {
    final jsonStr = jsonEncode(progressJson);
    _inMemoryStore['book_progress'] = jsonStr;

    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/book_progress.json');
      await file.writeAsString(jsonStr);
    }
  }

  /// Загружает прогресс книги.
  Future<Map<String, dynamic>?> loadBookProgress() async {
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/book_progress.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        return jsonDecode(content) as Map<String, dynamic>;
      }
    }
    final inMem = _inMemoryStore['book_progress'];
    if (inMem != null) {
      return jsonDecode(inMem) as Map<String, dynamic>;
    }
    return null;
  }

  /// Сохраняет пользовательский режим масштабирования интерфейса (`null` = Авто).
  Future<void> saveUiScale(double? scale) async {
    final jsonStr = jsonEncode({'scale': scale});
    _inMemoryStore['ui_scale'] = jsonStr;

    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/app_ui_scale.json');
      await file.writeAsString(jsonStr);
    }
  }

  /// Загружает пользовательский режим масштабирования интерфейса (`null` = Авто).
  Future<double?> loadUiScale({bool useTimeout = true}) async {
    final dir = await _getDirectory(useTimeout: useTimeout);
    if (dir != null) {
      final file = File('${dir.path}/app_ui_scale.json');
      if (await file.exists()) {
        try {
          final content = await file.readAsString();
          final map = jsonDecode(content) as Map<String, dynamic>;
          return (map['scale'] as num?)?.toDouble();
        } catch (_) {
          return null;
        }
      }
    }
    final inMem = _inMemoryStore['ui_scale'];
    if (inMem != null) {
      try {
        final map = jsonDecode(inMem) as Map<String, dynamic>;
        return (map['scale'] as num?)?.toDouble();
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Удаляет сохранённые глобальные настройки приложения.
  Future<void> clearSettings() async {
    _inMemoryStore.remove('app_settings');
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/app_settings.json');
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  /// Удаляет сохранённый прогресс книги (прочитанные уроки, закладки, тесты).
  Future<void> clearBookProgress() async {
    _inMemoryStore.remove('book_progress');
    final dir = await _getDirectory();
    if (dir != null) {
      final file = File('${dir.path}/book_progress.json');
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  /// Полностью сбрасывает прогресс пользователя: все сохранения, прогресс книги
  /// и пользовательские настройки модели (масштаб интерфейса сохраняется).
  Future<void> resetAllProgress() async {
    await deleteAllSaves();
    await clearBookProgress();
    await clearSettings();
  }
}
