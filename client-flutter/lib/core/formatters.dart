import 'package:intl/intl.dart';

String formatMoney(dynamic value) {
  final number = toDouble(value) ?? 0;
  final formatted = NumberFormat.decimalPattern('vi_VN').format(number);
  return '$formatted đ';
}

String formatCompactMoney(dynamic value) {
  final number = toDouble(value) ?? 0;
  if (number >= 1000000000) {
    return '${(number / 1000000000).toStringAsFixed(1)} tỷ';
  }
  if (number >= 1000000) {
    return '${(number / 1000000).toStringAsFixed(1)} tr';
  }
  if (number >= 1000) {
    return '${(number / 1000).toStringAsFixed(0)}K';
  }
  return number.toStringAsFixed(0);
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
