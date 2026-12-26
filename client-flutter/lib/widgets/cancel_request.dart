import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import 'common.dart';

// =====================================================================
// NHÃN HỌC PHÍ THEO TRẠNG THÁI PHIẾU THU
// Học phí chỉ "hoàn tất" khi trung tâm đã thu và ghi nhận phiếu thu.
// =====================================================================

String classTuitionLabel(MyClass item) {
  if (item.biKhoaHocPhi) return 'Chưa đủ điều kiện học';
  if (item.daThanhToanDuHocPhi) return 'Đã hoàn tất học phí';
  if (item.daThanhToanMotPhan) {
    final percent = item.hocPhi <= 0
        ? 0
        : ((item.daDong / item.hocPhi) * 100).round().clamp(0, 99);
    return 'Đã thanh toán $percent% học phí';
  }
  return 'Chưa thanh toán học phí';
}

Color classTuitionColor(MyClass item) {
  if (item.biKhoaHocPhi) return AppTheme.danger;
  if (item.daThanhToanDuHocPhi) return AppTheme.success;
  if (item.daThanhToanMotPhan) return AppTheme.warning;
  return AppTheme.warning;
}

String cancelRequestStatusLabel(String? status) {
  switch (status) {
    case 'ChoDuyet':
      return 'Chờ trung tâm duyệt';
    case 'DaDuyet':
      return 'Đã duyệt hủy';
    case 'TuChoi':
      return 'Bị từ chối';
    default:
      return 'Không có yêu cầu';
  }
}

Color cancelRequestStatusColor(String? status) {
  switch (status) {
    case 'ChoDuyet':
      return AppTheme.warning;
    case 'DaDuyet':
      return AppTheme.success;
    case 'TuChoi':
      return AppTheme.danger;
    default:
      return AppTheme.textSecondary;
  }
}

// =====================================================================
// HỘP THOẠI GỬI YÊU CẦU HỦY ĐĂNG KÝ (BẮT BUỘC NHẬP LÝ DO)
// =====================================================================

/// Mở hộp thoại nhập lý do và gửi yêu cầu hủy đăng ký lớp lên máy chủ.
/// Trả về `true` khi máy chủ đã ghi nhận yêu cầu ở trạng thái chờ duyệt.
Future<bool> guiYeuCauHuyDangKy(
  BuildContext context, {
  required MyClass item,
}) async {
  final lyDo = await showDialog<String>(
    context: context,
    builder: (_) => _CancelReasonDialog(item: item),
  );
  if (lyDo == null || lyDo.trim().isEmpty || !context.mounted) return false;

  try {
    await ApiClient.yeuCauHuyDangKy(item.ghiDanhId, lyDo.trim());
    if (!context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã gửi yêu cầu hủy đăng ký lớp ${item.maLop}. '
          'Vui lòng chờ trung tâm duyệt.',
        ),
        duration: const Duration(seconds: 5),
      ),
    );
    return true;
  } on ApiException catch (e) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(e.message)));
    return false;
  } catch (_) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Không gửi được yêu cầu hủy. Vui lòng thử lại.'),
      ),
    );
    return false;
  }
}

class _CancelReasonDialog extends StatefulWidget {
  final MyClass item;

  const _CancelReasonDialog({required this.item});

  @override
  State<_CancelReasonDialog> createState() => _CancelReasonDialogState();
}

class _CancelReasonDialogState extends State<_CancelReasonDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.delete_outline, color: AppTheme.danger, size: 22),
          SizedBox(width: 8),
          Expanded(child: Text('Yêu cầu hủy đăng ký')),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.maLop} • ${item.tenKhoaHoc}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Khai giảng: ${formatDate(item.khaiGiang ?? item.batDauLop)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.daDong > 0
                          ? 'Đã đóng ${formatMoney(item.daDong)} học phí — sẽ được hoàn lại nếu yêu cầu được duyệt trước khai giảng.'
                          : 'Học phí lớp này chưa thanh toán.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _controller,
                maxLines: 3,
                maxLength: 500,
                autofocus: true,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  labelText: 'Lý do hủy đăng ký *',
                  hintText:
                      'Ví dụ: Lịch học trùng với thời khóa biểu ở trường...',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 46),
                    child: Icon(Icons.edit_note_outlined),
                  ),
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) {
                    return 'Vui lòng nhập lý do hủy đăng ký';
                  }
                  if (text.length > 500) {
                    return 'Lý do hủy tối đa 500 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              const SoftBanner(
                icon: Icons.info_outline,
                color: AppTheme.primary,
                text:
                    'Yêu cầu sẽ được chuyển tới trung tâm để duyệt. Đăng ký chỉ thực sự bị hủy sau khi trung tâm duyệt.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Giữ lại'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
          icon: const Icon(Icons.send_outlined, size: 17),
          label: const Text('Gửi yêu cầu'),
        ),
      ],
    );
  }
}

// =====================================================================
// KHUNG HIỂN THỊ TRẠNG THÁI / PHẢN HỒI YÊU CẦU HỦY
// =====================================================================

/// Khung thông tin trạng thái yêu cầu hủy đăng ký (chờ duyệt / bị từ chối / đã duyệt).
class CancelRequestBanner extends StatelessWidget {
  final String trangThai;
  final String? lyDo;
  final String? phanHoi;
  final String? ngayTao;
  final String? ngayXuLy;
  final double hoanHocPhi;
  final EdgeInsetsGeometry margin;

  const CancelRequestBanner({
    super.key,
    required this.trangThai,
    this.lyDo,
    this.phanHoi,
    this.ngayTao,
    this.ngayXuLy,
    this.hoanHocPhi = 0,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final color = cancelRequestStatusColor(trangThai);
    final icon = switch (trangThai) {
      'ChoDuyet' => Icons.hourglass_top_rounded,
      'DaDuyet' => Icons.check_circle_outline,
      'TuChoi' => Icons.cancel_outlined,
      _ => Icons.info_outline,
    };
    final title = switch (trangThai) {
      'ChoDuyet' => 'Đang chờ trung tâm duyệt yêu cầu hủy đăng ký',
      'DaDuyet' => 'Trung tâm đã duyệt hủy đăng ký',
      'TuChoi' => 'Yêu cầu hủy đăng ký bị từ chối',
      _ => cancelRequestStatusLabel(trangThai),
    };

    final lines = <String>[];
    if (lyDo != null && lyDo!.trim().isNotEmpty) {
      lines.add('Lý do: ${lyDo!.trim()}');
    }
    if (phanHoi != null && phanHoi!.trim().isNotEmpty) {
      lines.add('Phản hồi từ trung tâm: ${phanHoi!.trim()}');
    }
    if (trangThai == 'DaDuyet' && hoanHocPhi > 0) {
      lines.add('Hoàn học phí: ${formatMoney(hoanHocPhi)}');
    }
    if (trangThai == 'ChoDuyet' &&
        ngayTao != null &&
        ngayTao!.trim().isNotEmpty) {
      lines.add('Gửi lúc: ${formatDateTime(ngayTao)}');
    }
    if (trangThai != 'ChoDuyet' &&
        ngayXuLy != null &&
        ngayXuLy!.trim().isNotEmpty) {
      lines.add('Xử lý lúc: ${formatDateTime(ngayXuLy)}');
    }

    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                for (final line in lines) ...[
                  const SizedBox(height: 3),
                  Text(
                    line,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: Color(0xFF374151),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung trạng thái yêu cầu hủy gắn với một lớp đã đăng ký ([MyClass]).
class MyClassCancelStatus extends StatelessWidget {
  final MyClass item;
  final EdgeInsetsGeometry margin;

  const MyClassCancelStatus({
    super.key,
    required this.item,
    this.margin = const EdgeInsets.only(top: 8),
  });

  @override
  Widget build(BuildContext context) {
    final status = item.yeuCauHuyTrangThai;
    if (status == null || status.isEmpty) return const SizedBox.shrink();
    return CancelRequestBanner(
      trangThai: status,
      lyDo: item.yeuCauHuyLyDo,
      phanHoi: item.yeuCauHuyPhanHoi,
      ngayTao: item.yeuCauHuyNgayTao,
      ngayXuLy: item.yeuCauHuyNgayXuLy,
      margin: margin,
    );
  }
}
