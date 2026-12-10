import 'bakery_preset.dart';
import 'furniture_preset.dart';
import 'textile_preset.dart';

/// Метаданные предприятия для экранов выбора бизнеса и запуска симуляции.
class EnterpriseCatalogEntry {
  final String businessId;
  final String presetId;
  final String shortTitle;
  final String levelLabel;
  final String description;
  final String economicHighlight;

  const EnterpriseCatalogEntry({
    required this.businessId,
    required this.presetId,
    required this.shortTitle,
    required this.levelLabel,
    required this.description,
    required this.economicHighlight,
  });
}

/// Каталог всех доступных предприятий симулятора («Пекарня», «Мебельная фабрика», «Швейное предприятие»).
abstract final class EnterprisesCatalog {
  static const List<EnterpriseCatalogEntry> entries = [
    EnterpriseCatalogEntry(
      businessId: 'bakery',
      presetId: 'bakery_default',
      shortTitle: 'Пекарня «Успех»',
      levelLabel: 'Начальный уровень',
      description:
          'Производство хлеба и выпечки. Скоропортящаяся продукция (1 день), высокая оборачиваемость и НДС 10%.',
      economicHighlight: 'Баланс 85 000 Br · Скоропорт 1 дн. · НДС 10%',
    ),
    EnterpriseCatalogEntry(
      businessId: 'furniture',
      presetId: FurniturePreset.presetId,
      shortTitle: 'Мебельная фабрика «Лесной Мастер»',
      levelLabel: 'Средний уровень',
      description:
          'Выпуск столов, шкафов и стульев. Высокая фондоёмкость (станки ЧПУ), склад ГП без ежедневной порчи и НДС 20%.',
      economicHighlight: 'Баланс 210 000 Br · Склад ГП · НДС 20%',
    ),
    EnterpriseCatalogEntry(
      businessId: 'textile',
      presetId: TextilePreset.presetId,
      shortTitle: 'Швейное предприятие «БелСтиль»',
      levelLabel: 'Сложный уровень',
      description:
          'Пошив одежды с высокой трудоёмкостью (14 сотрудников), выраженной сезонностью коллекций и расходами на логистику.',
      economicHighlight: 'Баланс 165 000 Br · Сезонность и ФОТ · НДС 20%',
    ),
  ];

  /// Возвращает пресет по `businessId` ('bakery', 'furniture', 'textile')
  /// или по `presetId` ('bakery_default', 'furniture_default', 'textile_default').
  static BakeryPreset presetById(String? id) {
    switch (id) {
      case 'furniture':
      case FurniturePreset.presetId:
        return FurniturePreset.create();
      case 'textile':
      case TextilePreset.presetId:
        return TextilePreset.create();
      case 'bakery':
      case 'bakery_default':
      default:
        return BakeryPreset.defaultPreset();
    }
  }

  /// Возвращает запись каталога по `businessId` или `presetId`.
  static EnterpriseCatalogEntry entryById(String? id) {
    for (final e in entries) {
      if (e.businessId == id || e.presetId == id) return e;
    }
    return entries.first;
  }
}
