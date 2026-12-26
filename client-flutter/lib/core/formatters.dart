import 'package:intl/intl.dart';

String formatMoney(dynamic value) {
  final number = (toDouble(value) ?? 0).roundToDouble();
  final formatter = NumberFormat.decimalPattern('vi_VN')
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = 0;
  return '${formatter.format(number)} đ';
}

String _compactNumber(double value) {
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

String formatCompactMoney(dynamic value) {
  final number = toDouble(value) ?? 0;
  if (number >= 1000000000) {
    return '${_compactNumber(number / 1000000000)} tỷ';
  }
  if (number >= 1000000) {
    return '${_compactNumber(number / 1000000)} tr';
  }
  if (number >= 1000) {
    return '${(number / 1000).round()}K';
  }
  return number.round().toString();
}

double? toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int toInt(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

String formatDate(dynamic value) {
  if (value == null) return '--';
  final text = value.toString();
  if (text.length < 10) return text;
  final parts = text.substring(0, 10).split('-');
  if (parts.length != 3) return text;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

String formatTime(dynamic value) {
  if (value == null) return '--:--';
  final text = value.toString();
  return text.length >= 5 ? text.substring(0, 5) : text;
}

String formatDateTime(dynamic value) {
  if (value == null) return '--';
  final text = value.toString();
  final date = formatDate(text);
  if (text.length >= 16) {
    return '$date • ${text.substring(11, 16)}';
  }
  return date;
}

String dayName(int day) {
  switch (day) {
    case 1:
      return 'Thứ 2';
    case 2:
      return 'Thứ 3';
    case 3:
      return 'Thứ 4';
    case 4:
      return 'Thứ 5';
    case 5:
      return 'Thứ 6';
    case 6:
      return 'Thứ 7';
    case 7:
      return 'Chủ nhật';
    default:
      return '--';
  }
}

String sessionStatusLabel(String? status) {
  switch (status) {
    case 'DaHoanThanh':
      return 'Đã hoàn thành';
    case 'DaLenLich':
      return 'Đã lên lịch';
    case 'Huy':
      return 'Đã hủy';
    default:
      return status ?? '--';
  }
}

String enrollmentStatusLabel(String? status) {
  switch (status) {
    case 'DangHoc':
      return 'Đang học';
    case 'BaoLuu':
      return 'Bảo lưu';
    case 'HoanThanh':
      return 'Hoàn thành';
    case 'Huy':
      return 'Đã hủy';
    default:
      return status ?? '--';
  }
}

String paymentMethodLabel(String? method) {
  switch (method) {
    case 'TIEN_MAT':
      return 'Tiền mặt';
    case 'CHUYEN_KHOAN':
      return 'Chuyển khoản';
    case 'THE':
      return 'Thẻ';
    default:
      return method ?? '--';
  }
}

/// Tên thứ đầy đủ theo ISODOW (1 = Thứ Hai … 7 = Chủ nhật).
String weekdayName(int isoWeekday) {
  switch (isoWeekday) {
    case 1:
      return 'Thứ Hai';
    case 2:
      return 'Thứ Ba';
    case 3:
      return 'Thứ Tư';
    case 4:
      return 'Thứ Năm';
    case 5:
      return 'Thứ Sáu';
    case 6:
      return 'Thứ Bảy';
    case 7:
      return 'Chủ nhật';
    default:
      return '--';
  }
}

/// Lấy phần ngày `YYYY-MM-DD` từ chuỗi ngày/giờ.
String dateOnly(dynamic value) {
  if (value == null) return '';
  final text = value.toString();
  return text.length >= 10 ? text.substring(0, 10) : text;
}

/// Cắt giờ `HH:mm` từ chuỗi giờ `HH:mm:ss` hoặc timestamp.
String timeOnly(dynamic value) {
  if (value == null) return '';
  final text = value.toString();
  if (text.length >= 16 && text.contains(' ')) {
    return text.substring(11, 16);
  }
  return text.length >= 5 ? text.substring(0, 5) : text;
}

/// Giờ tường Việt Nam (không kèm múi giờ) → DateTime dùng cho so sánh/lịch.
DateTime? parseWallClock(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  final candidate = text.contains('T') ? text : text.replaceFirst(' ', 'T');
  return DateTime.tryParse(
    candidate.length > 19 ? candidate.substring(0, 19) : candidate,
  );
}

DateTime? parseDateOnly(dynamic value) {
  final text = dateOnly(value);
  if (text.length < 10) return null;
  return DateTime.tryParse(text);
}

String formatDateOnly(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatDateNumeric(DateTime date) => formatDate(formatDateOnly(date));

/// Tiêu đề ngày đầy đủ: "Thứ Hai, 21/12/2026".
String formatDayHeading(DateTime date) =>
    '${weekdayName(date.weekday)}, ${formatDateNumeric(date)}';

DateTime dateOnlyDateTime(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// Thứ Hai của tuần chứa [date].
DateTime startOfWeek(DateTime date) {
  final d = dateOnlyDateTime(date);
  return d.subtract(Duration(days: d.weekday - 1));
}

/// Gợi ý thời hạn nộp bài so với thời điểm hiện tại (giờ tường VN).
String deadlineHint(String? hanNop, String? nowWallClock) {
  if (hanNop == null || hanNop.isEmpty) return 'Không giới hạn thời gian';
  final deadline = parseWallClock(hanNop);
  final now = parseWallClock(nowWallClock) ?? DateTime.now();
  if (deadline == null) return 'Hạn ${formatDateTime(hanNop)}';
  final diff = deadline.difference(now);
  if (diff.isNegative) {
    final overdue = -diff;
    if (overdue.inDays >= 1) return 'Đã quá hạn ${overdue.inDays} ngày';
    if (overdue.inHours >= 1) return 'Đã quá hạn ${overdue.inHours} giờ';
    return 'Đã quá hạn ${overdue.inMinutes} phút';
  }
  if (diff.inDays >= 1) return 'Còn ${diff.inDays} ngày';
  if (diff.inHours >= 1) return 'Còn ${diff.inHours} giờ';
  return 'Còn ${diff.inMinutes} phút';
}
