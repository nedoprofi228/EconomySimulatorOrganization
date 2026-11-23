import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Виджет для легковесного отображения Markdown без внешних зависимостей.
///
/// Поддерживает:
/// - Абзацы текста;
/// - Маркированные списки (`- ` или `* ` в начале строки);
/// - Жирное начертание `**жирный**` (FontWeight.w600);
/// - Курсивное начертание `*курсив*` (FontStyle.italic).
class SimpleMarkdownText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final double paragraphSpacing;

  const SimpleMarkdownText({
    super.key,
    required this.text,
    this.style,
    this.textAlign,
    this.paragraphSpacing = AppSpacing.xs,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? AppTextStyles.bodyMedium;
    final lines = text.split('\n');

    final children = <Widget>[];
    var i = 0;

    while (i < lines.length) {
      final line = lines[i].trimRight();

      // Пустая строка — разделитель
      if (line.trim().isEmpty) {
        if (children.isNotEmpty && i + 1 < lines.length) {
          children.add(SizedBox(height: paragraphSpacing));
        }
        i++;
        continue;
      }

      // Маркированный список
      if (line.trimLeft().startsWith('- ') ||
          line.trimLeft().startsWith('* ')) {
        final content = line.trimLeft().substring(2).trim();
        children.add(
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 2.0, bottom: 2.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: baseStyle.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: baseStyle,
                      children: _parseInlineMarkdown(content, baseStyle),
                    ),
                    textAlign: textAlign ?? TextAlign.start,
                  ),
                ),
              ],
            ),
          ),
        );
        i++;
        continue;
      }

      // Обычный абзац (собираем непрерывные строки)
      final paragraphLines = <String>[line.trim()];
      while (i + 1 < lines.length) {
        final next = lines[i + 1].trimRight();
        if (next.trim().isEmpty ||
            next.trimLeft().startsWith('- ') ||
            next.trimLeft().startsWith('* ')) {
          break;
        }
        paragraphLines.add(next.trim());
        i++;
      }

      final paragraphText = paragraphLines.join(' ');
      children.add(
        Padding(
          padding: EdgeInsets.symmetric(vertical: paragraphSpacing / 2),
          child: Text.rich(
            TextSpan(
              style: baseStyle,
              children: _parseInlineMarkdown(paragraphText, baseStyle),
            ),
            textAlign: textAlign ?? TextAlign.start,
          ),
        ),
      );
      i++;
    }

    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    if (children.length == 1) {
      return children.first;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  /// Парсит инлайн-разметку: `**жирный**` и `*курсив*`.
  static List<InlineSpan> _parseInlineMarkdown(
    String raw,
    TextStyle baseStyle,
  ) {
    final spans = <InlineSpan>[];
    // Регулярное выражение для поиска **жирного** или *курсива*
    final regExp = RegExp(r'(\*\*([^*]+)\*\*|\*([^*]+)\*)');
    int lastMatchEnd = 0;

    for (final match in regExp.allMatches(raw)) {
      if (match.start > lastMatchEnd) {
        spans.add(
          TextSpan(
            text: raw.substring(lastMatchEnd, match.start),
            style: baseStyle,
          ),
        );
      }

      if (match.group(2) != null) {
        // **жирный**
        spans.add(
          TextSpan(
            text: match.group(2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        );
      } else if (match.group(3) != null) {
        // *курсив*
        spans.add(
          TextSpan(
            text: match.group(3),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < raw.length) {
      spans.add(TextSpan(text: raw.substring(lastMatchEnd), style: baseStyle));
    }

    return spans;
  }
}
