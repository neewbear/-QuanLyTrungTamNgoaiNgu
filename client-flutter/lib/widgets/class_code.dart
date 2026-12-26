import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Thông tin nhận diện theo ngôn ngữ của mã lớp (ENG, CN, JP, KR, FR, IT).
class ClassLanguageInfo {
  final String label;
  final Color color;

  const ClassLanguageInfo(this.label, this.color);
}

const ClassLanguageInfo _fallbackLanguage = ClassLanguageInfo(
  'Lớp học',
  AppTheme.primary,
);

/// Màu + tên ngôn ngữ suy ra từ tiền tố mã lớp.
/// ENG: Tiếng Anh, CN: Tiếng Trung, JP: Tiếng Nhật, KR: Tiếng Hàn,
/// FR: Tiếng Pháp, IT: Tin học.
ClassLanguageInfo languageInfoForClassCode(String code) {
  final upper = code.trim().toUpperCase();
  if (upper.startsWith('ENG')) {
    return const ClassLanguageInfo('Tiếng Anh', Color(0xFF0E6678));
  }
  if (upper.startsWith('CN')) {
    return const ClassLanguageInfo('Tiếng Trung', Color(0xFFB0463C));
  }
  if (upper.startsWith('JP')) {
    return const ClassLanguageInfo('Tiếng Nhật', Color(0xFF9A4F6B));
  }
  if (upper.startsWith('KR')) {
    return const ClassLanguageInfo('Tiếng Hàn', Color(0xFF4C5EA6));
  }
  if (upper.startsWith('FR')) {
    return const ClassLanguageInfo('Tiếng Pháp', Color(0xFF3C6DB0));
  }
  if (upper.startsWith('IT')) {
    return const ClassLanguageInfo('Tin học', Color(0xFFA2681E));
  }
  return _fallbackLanguage;
}

String languageLabelForClassCode(String code) =>
    languageInfoForClassCode(code).label;

/// Chip mã lớp có chấm màu nhận diện theo ngôn ngữ.
/// - [large] dùng làm tiêu đề thẻ lớp (chữ lớn hơn, bo góc rộng hơn).
/// - Mặc định là chip nhỏ gọn trong các dòng thông tin.
class ClassCodeChip extends StatelessWidget {
  final String code;
  final bool large;

  const ClassCodeChip(this.code, {super.key, this.large = false});

  @override
  Widget build(BuildContext context) {
    final info = languageInfoForClassCode(code);
    final radius = large ? 10.0 : 7.0;
    final dot = large ? 7.0 : 6.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 10 : 8,
        vertical: large ? 5 : 3,
      ),
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: info.color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              color: info.color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: large ? 6 : 5),
          Text(
            code,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: TextStyle(
              fontSize: large ? 13.5 : 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.1,
              height: 1.2,
              color: info.color,
            ),
          ),
        ],
      ),
    );
  }
}
