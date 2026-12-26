import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/link_opener.dart';
import '../widgets/cancel_request.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'assignment_detail_screen.dart';

/// Chi tiết lớp học của học viên: thông tin lớp, lịch cố định, bài tập, tài liệu,
/// điểm số, chuyên cần và tình trạng học phí (thao tác hủy đăng ký nằm trong
/// mục Đăng ký học phần).
class ClassDetailScreen extends StatefulWidget {
  final int lopId;

  const ClassDetailScreen({super.key, required this.lopId});

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  ClassDetail? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _detail == null;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/lop/${widget.lopId}');
      if (!mounted) return;
      setState(() {
        _detail = ClassDetail.fromJson(raw as Map<String, dynamic>);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được thông tin lớp học.';
        _loading = false;
      });
    }
  }

  Future<void> _openAssignment(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AssignmentDetailScreen(baiTapId: id)),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _detail == null ? 'Chi tiết lớp học' : 'Lớp ${_detail!.lop.maLop}',
        ),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView();
    if (_error != null && _detail == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    final detail = _detail;
    if (detail == null) {
      return ErrorState(
        message: _error ?? 'Không tải được thông tin lớp học.',
        onRetry: _load,
      );
    }
    final btCount = detail.baiTap.length;
    final tlCount = detail.taiLieu.length;
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Material(
            color: AppTheme.primary,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: AppTheme.accent,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xCCFFFFFF),
              tabs: [
                const Tab(text: 'Tổng quan'),
                const Tab(text: 'Lịch cố định'),
                Tab(text: 'Bài tập ($btCount)'),
                Tab(text: 'Tài liệu ($tlCount)'),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: TabBarView(
                children: [
                  _buildOverviewTab(detail),
                  _buildScheduleTab(detail),
                  _buildAssignmentsTab(detail),
                  _buildMaterialsTab(detail),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(ClassDetail detail) {
    final lop = detail.lop;
    final cc = detail.chuyenCan;
    final statusColor = classStatusColor(lop.trangThaiLop);
    final scheduleText = detail.lichHoc
        .map(
          (s) =>
              '${weekdayName(s.thuTrongTuan)} ${timeOnly(s.gioBatDau)}–${timeOnly(s.gioKetThuc)}',
        )
        .join(' • ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.primaryDark, AppTheme.primaryLight],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.20),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(right: -30, top: -40, child: _heroRing(118, 0.09)),
              Positioned(right: 44, bottom: -58, child: _heroRing(100, 0.06)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lop.tenKhoaHoc,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: classStatusLabel(lop.trangThaiLop),
                          color: statusColor == AppTheme.textSecondary
                              ? Colors.white
                              : statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${lop.maLop} • ${lop.tenMon}${(lop.trinhDo ?? '').isNotEmpty ? ' • Trình độ ${lop.trinhDo}' : ''}',
                      style: const TextStyle(
                        color: Color(0xDDFFFFFF),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (lop.moTa != null && lop.moTa!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        lop.moTa!.trim(),
                        style: const TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: cc.tongBuoi == 0
                            ? 0
                            : (cc.daHoc / cc.tongBuoi).clamp(0, 1).toDouble(),
                        minHeight: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        color: AppTheme.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Đã học ${cc.daHoc}/${cc.tongBuoi} buổi (${cc.tongBuoi == 0 ? 0 : (cc.daHoc * 100 / cc.tongBuoi).round()}%)'
                            '${cc.soBuoiHuy > 0 ? ' • ${cc.soBuoiHuy} buổi hủy' : ''}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          lop.biKhoaHocPhi
                              ? 'Chưa đủ điều kiện học'
                              : lop.daThanhToanDuHocPhi
                              ? 'Đã hoàn tất học phí'
                              : lop.daDong > 0
                              ? 'Đã thanh toán ${(lop.hocPhi <= 0 ? 0 : (lop.daDong * 100 / lop.hocPhi).round())}%'
                              : 'Chưa thanh toán học phí',
                          style: const TextStyle(
                            color: Color(0xDDFFFFFF),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Thông tin lớp học'),
        InfoCard(
          child: Column(
            children: [
              LabelValue(label: 'Giáo viên', value: lop.tenGiaoVien),
              LabelValue(label: 'Phòng học', value: lop.tenPhong),
              LabelValue(
                label: 'Khai giảng',
                value: formatDate(lop.batDauLop ?? lop.khaiGiang),
              ),
              LabelValue(
                label: 'Kết thúc',
                value: formatDate(lop.ketThucLop ?? lop.beGiang),
              ),
              LabelValue(
                label: 'Lịch cố định',
                value: scheduleText.isEmpty ? '--' : scheduleText,
              ),
              LabelValue(label: 'Học phí', value: formatMoney(lop.hocPhi)),
              LabelValue(
                label: 'Đã thanh toán',
                value: formatMoney(lop.daDong),
              ),
              LabelValue(
                label: 'Còn phải đóng',
                value: lop.daThanhToanDuHocPhi ? '0 đ' : formatMoney(lop.conNo),
              ),
              LabelValue(
                label: 'Trạng thái học phí',
                value: classTuitionLabel(lop),
              ),
              LabelValue(
                label: 'Ngày đăng ký',
                value: formatDate(lop.ngayGhiDanh),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (lop.biKhoaHocPhi)
          const SoftBanner(
            icon: Icons.lock_outline,
            color: AppTheme.danger,
            text:
                'Lớp đã bắt đầu nhưng học phí chưa hoàn tất. Bạn chưa đủ điều kiện học: tài liệu và bài tập của lớp tạm ẩn, không thể nộp bài tập cho tới khi trung tâm ghi nhận đủ học phí.',
          )
        else if (lop.daThanhToanDuHocPhi)
          const SoftBanner(
            icon: Icons.verified_outlined,
            color: AppTheme.success,
            text:
                'Học phí lớp này đã được trung tâm ghi nhận thanh toán đầy đủ.',
          )
        else if (lop.daDong > 0)
          SoftBanner(
            icon: Icons.info_outline,
            color: AppTheme.warning,
            text:
                'Đã thanh toán ${formatMoney(lop.daDong)}/${formatMoney(lop.hocPhi)}. '
                'Còn lại ${formatMoney(lop.conNo)} — vui lòng liên hệ văn phòng trung tâm để hoàn tất.',
          )
        else
          const SoftBanner(
            icon: Icons.info_outline,
            color: AppTheme.warning,
            text: 'Học phí chưa được thanh toán. Trạng thái "hoàn tất học phí" sẽ cập nhật ngay khi trung tâm thu tiền và lập phiếu thu.',
          ),
        if (lop.yeuCauHuyTrangThai != null &&
            lop.yeuCauHuyTrangThai!.isNotEmpty) ...[
          const SizedBox(height: 10),
          MyClassCancelStatus(item: lop, margin: EdgeInsets.zero),
        ],
        if (lop.coTheYeuCauHuy) ...[
          const SizedBox(height: 10),
          const SoftBanner(
            icon: Icons.info_outline,
            color: AppTheme.primary,
            text: 'Cần hủy đăng ký lớp? Vào Tổng quan → Đăng ký học phần, chọn lớp và gửi yêu cầu kèm lý do để trung tâm duyệt.',
          ),
        ],
        const SectionTitle('Chuyên cần'),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tỷ lệ có mặt ${cc.tyLeChuyenCan.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ),
                  StatusChip(
                    label: '${cc.daHoc}/${cc.tongBuoi} buổi',
                    color: AppTheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (cc.tyLeChuyenCan / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE5E7EB),
                  color: cc.tyLeChuyenCan >= 80
                      ? AppTheme.success
                      : AppTheme.warning,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _miniStat('Có mặt', cc.coMat, AppTheme.success),
                  ),
                  Expanded(
                    child: _miniStat('Đi muộn', cc.diMuon, AppTheme.warning),
                  ),
                  Expanded(
                    child: _miniStat(
                      'Vắng phép',
                      cc.vangCoPhep,
                      AppTheme.warning,
                    ),
                  ),
                  Expanded(
                    child: _miniStat(
                      'Không phép',
                      cc.vangKhongPhep,
                      AppTheme.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: cc.chiTietBuoi.isEmpty
                      ? null
                      : () => showAttendanceSessionsSheet(
                          context,
                          maLop: lop.maLop,
                          tenKhoaHoc: lop.tenKhoaHoc,
                          sessions: cc.chiTietBuoi,
                        ),
                  icon: const Icon(Icons.event_note_outlined, size: 18),
                  label: Text('Chi tiết ${cc.chiTietBuoi.length} buổi'),
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Điểm số'),
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Điểm tổng kết (đã công bố)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    detail.diem.diemTongKet == null
                        ? 'Chưa tổng kết'
                        : detail.diem.diemTongKet!.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _scoreColor(detail.diem.diemTongKet),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (detail.diem.bangDiem.isEmpty)
                const Text(
                  'Chưa có đầu điểm nào được công bố.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                )
              else
                for (final g in detail.diem.bangDiem)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.tenDauDiem,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        Text(
                          'Hệ số ${g.heSo.toStringAsFixed(g.heSo == g.heSo.roundToDouble() ? 0 : 1)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 44,
                          child: Text(
                            g.diemSo == null
                                ? '--'
                                : g.diemSo!.toStringAsFixed(1),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: _scoreColor(g.diemSo),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              if (lop.soBuoi > 0) ...[
                const SizedBox(height: 8),
                SoftBanner(
                  icon: Icons.info_outline,
                  color: AppTheme.textSecondary,
                  text:
                      'Khóa học gồm ${lop.soBuoi} buổi. Điểm chỉ hiển thị sau khi giáo viên công bố.',
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double? score) {
    if (score == null) return AppTheme.textSecondary;
    if (score >= 8) return AppTheme.success;
    if (score >= 5) return AppTheme.primary;
    return AppTheme.danger;
  }

  Widget _miniStat(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _heroRing(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha * 0.55),
        border: Border.all(
          color: Colors.white.withValues(alpha: alpha + 0.06),
          width: 1.3,
        ),
      ),
    );
  }

  Widget _buildScheduleTab(ClassDetail detail) {
    final lop = detail.lop;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (detail.lichHoc.isEmpty)
          const InfoCard(
            child: EmptyState(
              message: 'Lớp chưa có lịch học cố định.',
              icon: Icons.calendar_today_outlined,
            ),
          )
        else
          for (final slot in detail.lichHoc)
            InfoCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 96,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.soft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          weekdayName(slot.thuTrongTuan),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${timeOnly(slot.gioBatDau)} – ${timeOnly(slot.gioKetThuc)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${slot.maLop} • ${slot.tenKhoaHoc}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Phòng ${slot.tenPhong} • GV ${slot.tenGiaoVien}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 4),
        SoftBanner(
          icon: Icons.event_note_outlined,
          color: AppTheme.primary,
          text:
              'Lịch cố định theo tuần của lớp ${lop.maLop}. Xem lịch từng ngày, buổi hủy và điểm danh tại mục Lịch học.',
        ),
      ],
    );
  }

  Widget _buildAssignmentsTab(ClassDetail detail) {
    if (detail.lop.biKhoaHocPhi) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          InfoCard(
            margin: EdgeInsets.all(16),
            child: EmptyState(
              message:
                  'Chưa đủ điều kiện học — vui lòng hoàn tất học phí để xem và nộp bài tập của lớp này.',
              icon: Icons.lock_outline,
            ),
          ),
        ],
      );
    }
    if (detail.baiTap.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          InfoCard(
            margin: EdgeInsets.all(16),
            child: EmptyState(
              message: 'Lớp chưa có bài tập nào.',
              icon: Icons.assignment_outlined,
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        for (final item in detail.baiTap)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AssignmentCard(
              item: item,
              onTap: () => _openAssignment(item.id),
            ),
          ),
      ],
    );
  }

  Widget _buildMaterialsTab(ClassDetail detail) {
    if (detail.lop.biKhoaHocPhi) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          InfoCard(
            margin: EdgeInsets.all(16),
            child: EmptyState(
              message:
                  'Chưa đủ điều kiện học — vui lòng hoàn tất học phí để xem tài liệu của lớp này.',
              icon: Icons.lock_outline,
            ),
          ),
        ],
      );
    }
    if (detail.taiLieu.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          InfoCard(
            margin: EdgeInsets.all(16),
            child: EmptyState(
              message: 'Lớp chưa có tài liệu nào được đăng.',
              icon: Icons.menu_book_outlined,
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        for (final item in detail.taiLieu)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MaterialCard(
              item: item,
              onOpen: () => openLearningLink(context, item.duongDan),
            ),
          ),
      ],
    );
  }
}
