import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import 'class_code.dart';
import 'common.dart';

// =====================================================================
// NHÃN & MÀU TRẠNG THÁI DÙNG CHUNG
// =====================================================================

String classStatusLabel(String? status) {
  switch (status) {
    case 'SAP_KHAI_GIANG':
      return 'Sắp khai giảng';
    case 'DANG_HOC':
      return 'Đang học';
    case 'DA_KET_THUC':
      return 'Đã kết thúc';
    case 'HUY':
      return 'Đã hủy';
    default:
      return status ?? '--';
  }
}

Color classStatusColor(String? status) {
  switch (status) {
    case 'SAP_KHAI_GIANG':
      return AppTheme.primary;
    case 'DANG_HOC':
      return AppTheme.success;
    case 'DA_KET_THUC':
      return AppTheme.textSecondary;
    case 'HUY':
      return AppTheme.danger;
    default:
      return AppTheme.textSecondary;
  }
}

String enrollmentStatusLabelVi(String? status) {
  switch (status) {
    case 'DangHoc':
      return 'Đang theo học';
    case 'HoanThanh':
      return 'Đã hoàn thành';
    case 'BaoLuu':
      return 'Bảo lưu';
    case 'Huy':
      return 'Đã hủy';
    default:
      return status ?? '--';
  }
}

Color enrollmentStatusColor(String? status) {
  switch (status) {
    case 'DangHoc':
      return AppTheme.success;
    case 'HoanThanh':
      return AppTheme.primary;
    case 'BaoLuu':
      return AppTheme.warning;
    case 'Huy':
      return AppTheme.danger;
    default:
      return AppTheme.textSecondary;
  }
}

String assignmentTinhTrangLabel(String? value) {
  switch (value) {
    case 'ChuaNop':
      return 'Chưa nộp';
    case 'QuaHan':
      return 'Quá hạn';
    case 'DaNop':
      return 'Đã nộp • chờ chấm';
    case 'DaCham':
      return 'Đã chấm';
    default:
      return value ?? '--';
  }
}

Color assignmentTinhTrangColor(String? value) {
  switch (value) {
    case 'ChuaNop':
      return AppTheme.warning;
    case 'QuaHan':
      return AppTheme.danger;
    case 'DaNop':
      return AppTheme.primary;
    case 'DaCham':
      return AppTheme.success;
    default:
      return AppTheme.textSecondary;
  }
}

String assignmentTypeLabel(String? value) {
  switch (value) {
    case 'BAI_TAP':
      return 'Bài tập';
    case 'BAI_KIEM_TRA':
      return 'Bài kiểm tra';
    case 'TEST_ONLINE':
      return 'Trắc nghiệm online';
    default:
      return value ?? 'Bài tập';
  }
}

IconData assignmentTypeIcon(String? value) {
  switch (value) {
    case 'BAI_TAP':
      return Icons.edit_note_outlined;
    case 'BAI_KIEM_TRA':
      return Icons.fact_check_outlined;
    case 'TEST_ONLINE':
      return Icons.quiz_outlined;
    default:
      return Icons.assignment_outlined;
  }
}

Color assignmentTypeColor(String? value) {
  switch (value) {
    case 'BAI_TAP':
      return AppTheme.primary;
    case 'BAI_KIEM_TRA':
      return AppTheme.warning;
    case 'TEST_ONLINE':
      return const Color(0xFF6D28D9);
    default:
      return AppTheme.primary;
  }
}

String? attendanceStatusLabelVi(String? value) {
  switch (value) {
    case 'CoMat':
      return 'Có mặt';
    case 'DiMuon':
      return 'Đi muộn';
    case 'VangCoPhep':
      return 'Vắng có phép';
    case 'VangKhongPhep':
      return 'Vắng không phép';
    default:
      return null;
  }
}

Color attendanceStatusColor(String? value) {
  switch (value) {
    case 'CoMat':
      return AppTheme.success;
    case 'DiMuon':
      return AppTheme.warning;
    case 'VangCoPhep':
      return AppTheme.warning;
    case 'VangKhongPhep':
      return AppTheme.danger;
    default:
      return AppTheme.textSecondary;
  }
}

/// Nhãn trạng thái một buổi học trong chi tiết chuyên cần.
String attendanceSessionLabel(AttendanceSession session) {
  if (session.laHuy) return 'Đã hủy';
  final status = session.diemDanh;
  if (status != null && status.isNotEmpty) {
    return attendanceStatusLabelVi(status) ?? status;
  }
  if (session.daHoc) return 'Chưa điểm danh';
  return 'Chưa học';
}

Color attendanceSessionColor(AttendanceSession session) {
  if (session.laHuy) return AppTheme.textSecondary;
  final status = session.diemDanh;
  if (status != null && status.isNotEmpty) {
    return attendanceStatusColor(status);
  }
  if (session.daHoc) return AppTheme.warning;
  return AppTheme.textSecondary;
}

/// Bảng chi tiết từng buổi học (ngày, giờ, trạng thái buổi, điểm danh, ghi chú).
Future<void> showAttendanceSessionsSheet(
  BuildContext context, {
  required String maLop,
  required String tenKhoaHoc,
  required List<AttendanceSession> sessions,
}) {
  final active = sessions.where((s) => !s.laHuy).toList();
  final daDiemDanh = active.where((s) => s.diemDanh != null).length;
  final vang = active
      .where(
        (s) => s.diemDanh == 'VangCoPhep' || s.diemDanh == 'VangKhongPhep',
      )
      .length;
  final huy = sessions.length - active.length;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      final height = MediaQuery.of(sheetContext).size.height;
      return SafeArea(
        top: false,
        child: SizedBox(
          height: height * 0.78,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chi tiết buổi học • $maLop',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tenKhoaHoc,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${active.length} buổi học • $daDiemDanh đã điểm danh'
                            ' • $vang vắng${huy > 0 ? ' • $huy buổi hủy' : ''}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      tooltip: 'Đóng',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: sessions.isEmpty
                    ? const EmptyState(
                        message: 'Lớp chưa có buổi học nào.',
                        icon: Icons.event_busy_outlined,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        itemCount: sessions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final s = sessions[index];
                          final color = attendanceSessionColor(s);
                          final label = attendanceSessionLabel(s);
                          final timeRange =
                              '${timeOnly(s.gioBatDau)} – ${timeOnly(s.gioKetThuc)}';
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: s.laHuy
                                  ? const Color(0xFFF9FAFB)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFE3ECEC),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTheme.soft,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Text(
                                    '${s.soThuTu}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Buổi ${s.soThuTu} • ${weekdayName(s.thuTrongTuan)}, ${formatDate(s.ngay)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: s.laHuy
                                              ? AppTheme.textSecondary
                                              : const Color(0xFF111827),
                                          decoration: s.laHuy
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        timeRange,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      if (s.ghiChu != null &&
                                          s.ghiChu!.trim().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Ghi chú: ${s.ghiChu!.trim()}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(label: label, color: color),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String materialTypeLabel(String? value) {
  switch (value) {
    case 'PDF':
      return 'PDF';
    case 'BAI_DOC':
      return 'Bài đọc';
    case 'VIDEO':
      return 'Video';
    case 'BAI_TAP':
      return 'Bài tập';
    case 'KHAC':
      return 'Khác';
    default:
      return value ?? 'Khác';
  }
}

IconData materialTypeIcon(String? value) {
  switch (value) {
    case 'PDF':
      return Icons.picture_as_pdf_outlined;
    case 'BAI_DOC':
      return Icons.article_outlined;
    case 'VIDEO':
      return Icons.play_circle_outline;
    case 'BAI_TAP':
      return Icons.edit_note_outlined;
    case 'KHAC':
      return Icons.folder_outlined;
    default:
      return Icons.insert_drive_file_outlined;
  }
}

Color materialTypeColor(String? value) {
  switch (value) {
    case 'PDF':
      return AppTheme.danger;
    case 'BAI_DOC':
      return AppTheme.primary;
    case 'VIDEO':
      return const Color(0xFF6D28D9);
    case 'BAI_TAP':
      return AppTheme.warning;
    case 'KHAC':
      return AppTheme.textSecondary;
    default:
      return AppTheme.primary;
  }
}

String supportStatusLabel(String? value) {
  switch (value) {
    case 'Moi':
      return 'Đang mở';
    case 'DangXuLy':
      return 'Đang xử lý';
    case 'DaGiaiQuyet':
      return 'Đã giải quyết';
    case 'DaHuy':
      return 'Đã hủy';
    case 'TuChoi':
      return 'Từ chối';
    default:
      return value ?? '--';
  }
}

Color supportStatusColor(String? value) {
  switch (value) {
    case 'Moi':
      return AppTheme.warning;
    case 'DangXuLy':
      return AppTheme.primary;
    case 'DaGiaiQuyet':
      return AppTheme.success;
    case 'DaHuy':
      return AppTheme.textSecondary;
    case 'TuChoi':
      return AppTheme.danger;
    default:
      return AppTheme.textSecondary;
  }
}

String supportTypeLabel(String? value) {
  switch (value) {
    case 'GOP_Y':
      return 'Góp ý';
    case 'HO_TRO':
      return 'Hỗ trợ học tập';
    case 'BAO_LOI':
      return 'Báo lỗi';
    default:
      return value ?? 'Hỗ trợ';
  }
}

String scheduleStateLabel(String stateKey) {
  switch (stateKey) {
    case 'huy':
      return 'Đã hủy';
    case 'da_hoc':
      return 'Đã học';
    case 'dang_dien_ra':
      return 'Đang diễn ra';
    case 'sap_dien_ra':
      return 'Sắp diễn ra';
    default:
      return '--';
  }
}

Color scheduleStateColor(String stateKey) {
  switch (stateKey) {
    case 'huy':
      return AppTheme.danger;
    case 'da_hoc':
      return AppTheme.success;
    case 'dang_dien_ra':
      return AppTheme.warning;
    case 'sap_dien_ra':
      return AppTheme.primary;
    default:
      return AppTheme.textSecondary;
  }
}

// =====================================================================
// THẺ HIỂN THỊ DÙNG CHUNG
// =====================================================================

/// Thẻ lớp học của học viên (dùng ở Tổng quan, Khóa học…).
class ClassCard extends StatelessWidget {
  final MyClass item;
  final VoidCallback? onTap;

  const ClassCard({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = classStatusColor(item.trangThaiLop);
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ClassCodeChip(item.maLop, large: true),
                ),
              ),
              const SizedBox(width: 6),
              if (item.trangThaiLop.isNotEmpty)
                StatusChip(
                  label: classStatusLabel(item.trangThaiLop),
                  color: statusColor,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.tenKhoaHoc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 14,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.tenGiaoVien,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.meeting_room_outlined,
                size: 14,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 3),
              Text(
                item.tenPhong,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              color: statusColor == AppTheme.textSecondary
                  ? AppTheme.primary
                  : statusColor,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đã học ${item.daHoc}/${item.tongBuoi} buổi (${item.progressPercent}%)',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              if (item.biKhoaHocPhi)
                const Text(
                  'Chưa đủ điều kiện học',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.danger,
                  ),
                )
              else if (item.daDongDu || item.conNo <= 0)
                const Text(
                  'Đã hoàn tất học phí',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.success,
                  ),
                )
              else
                Text(
                  item.daDong > 0
                      ? 'Đã thanh toán ${formatCompactMoney(item.daDong)}'
                      : 'Chưa thanh toán ${formatCompactMoney(item.conNo)}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.warning,
                  ),
                ),
            ],
          ),
          if (item.biKhoaHocPhi) ...[
            const SizedBox(height: 8),
            const SoftBanner(
              icon: Icons.lock_outline,
              color: AppTheme.danger,
              text:
                  'Lớp đã bắt đầu nhưng chưa hoàn tất học phí — chưa đủ điều kiện học.',
            ),
          ],
        ],
      ),
    );
  }
}

/// Thẻ bài tập dùng ở Tổng quan & danh sách Bài tập.
class AssignmentCard extends StatelessWidget {
  final Assignment item;
  final VoidCallback? onTap;
  final String? nowWallClock;

  const AssignmentCard({
    super.key,
    required this.item,
    this.onTap,
    this.nowWallClock,
  });

  @override
  Widget build(BuildContext context) {
    final stateColor = assignmentTinhTrangColor(item.tinhTrang);
    final typeColor = assignmentTypeColor(item.loai);
    final hint = deadlineHint(item.hanNop, nowWallClock);
    final overdue = item.quaHan && !item.daNop;
    final showScore = item.daCham && item.diem != null;
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon: assignmentTypeIcon(item.loai),
                color: typeColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.tieuDe,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.maLop} • ${item.tenKhoaHoc}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (showScore) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${item.diem!.toStringAsFixed(1)}/${item.diemToiDa.toStringAsFixed(item.diemToiDa == item.diemToiDa.roundToDouble() ? 0 : 1)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.success,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(
                label: assignmentTinhTrangLabel(item.tinhTrang),
                color: stateColor,
              ),
              StatusChip(
                label: assignmentTypeLabel(item.loai),
                color: typeColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 14,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.hanNop == null
                      ? 'Không giới hạn thời gian'
                      : 'Hạn nộp: ${formatDateTime(item.hanNop)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              if (item.conHan && !item.daNop)
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: overdue ? AppTheme.danger : AppTheme.primary,
                  ),
                )
              else if (overdue)
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.danger,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Thẻ tài liệu học tập.
class MaterialCard extends StatelessWidget {
  final LearningMaterial item;
  final VoidCallback? onOpen;

  const MaterialCard({super.key, required this.item, this.onOpen});

  @override
  Widget build(BuildContext context) {
    final color = materialTypeColor(item.loai);
    return InfoCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon: materialTypeIcon(item.loai), color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusChip(
                          label: materialTypeLabel(item.loai),
                          color: color,
                        ),
                        if (item.dungLuong != null &&
                            item.dungLuong!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            item.dungLuong!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.tieuDe,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.open_in_new,
                size: 18,
                color: onOpen == null
                    ? const Color(0xFFCBD5E1)
                    : AppTheme.primary,
              ),
            ],
          ),
          if (item.moTa != null && item.moTa!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.moTa!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.maLop} • ${item.tenKhoaHoc}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ),
              Text(
                formatDate(item.ngayDang),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Thẻ tin tức trung tâm.
class NewsCard extends StatelessWidget {
  final NewsItem item;
  final VoidCallback? onTap;

  const NewsCard({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusChip(label: item.danhMuc, color: AppTheme.primary),
              if (item.ghim)
                const StatusChip(label: 'Ghim', color: AppTheme.accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.tieuDe,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              height: 1.3,
              color: Color(0xFF111827),
            ),
          ),
          if (item.tomTat != null && item.tomTat!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.tomTat!.trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.event_outlined,
                size: 14,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                formatDate(item.ngayDang),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              const Text(
                'Xem chi tiết',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 16,
                color: AppTheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
