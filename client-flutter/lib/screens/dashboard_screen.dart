import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/sections.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/link_opener.dart';
import '../services/session.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'notices_screen.dart';

/// Trang tổng quan học viên: lời chào, thống kê nhanh, truy cập nhanh,
/// lớp đang học, buổi sắp tới, bài tập sắp hết hạn, thông báo và tin tức.
class DashboardScreen extends StatefulWidget {
  final ValueChanged<LmsSection> onOpenSection;
  final ValueChanged<int> onOpenClass;
  final ValueChanged<int> onOpenAssignment;
  final ValueChanged<int> onOpenNews;

  const DashboardScreen({
    super.key,
    required this.onOpenSection,
    required this.onOpenClass,
    required this.onOpenAssignment,
    required this.onOpenNews,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/tong-quan');
      if (!mounted) return;
      setState(() {
        _data = DashboardData.fromJson(raw as Map<String, dynamic>);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.unauthorized
            ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
            : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được dữ liệu tổng quan. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _openNotices() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NoticesScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _openNotice(NoticeItem item) async {
    if (!item.daDoc) {
      try {
        await ApiClient.post('/client/thong-bao/${item.id}/doc', const {});
      } catch (_) {
        // Không chặn việc mở lớp nếu cập nhật trạng thái đọc thất bại.
      }
      if (!mounted) return;
      await _load();
    }
    if (!mounted) return;
    if (item.lopId > 0) widget.onOpenClass(item.lopId);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) return const LoadingView();
    if (_error != null && _data == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    final data = _data;
    if (data == null) {
      return ErrorState(
        message: _error ?? 'Không tải được dữ liệu tổng quan.',
        onRetry: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildHero(data),
          const SizedBox(height: 14),
          _buildStats(data),
          if (data.thongKe.soLopChoHocPhi > 0) ...[
            const SizedBox(height: 12),
            SoftBanner(
              icon: Icons.lock_outline,
              color: AppTheme.danger,
              text:
                  '${data.thongKe.soLopChoHocPhi} lớp đã bắt đầu nhưng chưa hoàn tất học phí — bạn chưa đủ điều kiện học các lớp đó cho tới khi đóng đủ học phí.',
            ),
          ],
          const SectionTitle('Truy cập nhanh'),
          _buildQuickAccess(data),
          SectionTitle(
            'Lớp đang học',
            action: TextButton(
              onPressed: () => widget.onOpenSection(LmsSection.courses),
              child: const Text('Xem tất cả'),
            ),
          ),
          if (data.lopDangHoc.isEmpty)
            InfoCard(
              child: EmptyState(
                message: 'Bạn chưa ghi danh lớp học nào đang diễn ra.',
                icon: Icons.school_outlined,
                action: OutlinedButton.icon(
                  onPressed: () => widget.onOpenSection(LmsSection.courses),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Khám phá khóa học'),
                ),
              ),
            )
          else
            AutoGrid(
              minItemWidth: 290,
              maxColumns: 3,
              children: [
                for (final item in data.lopDangHoc)
                  ClassCard(
                    item: item,
                    onTap: () => widget.onOpenClass(item.lopId),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final upcoming = _buildUpcoming(data);
              final deadlines = _buildDeadlines(data);
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [upcoming, deadlines],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: upcoming),
                  const SizedBox(width: 16),
                  Expanded(child: deadlines),
                ],
              );
            },
          ),
          SectionTitle(
            'Thông báo gần nhất',
            action: TextButton(
              onPressed: _openNotices,
              child: const Text('Xem tất cả'),
            ),
          ),
          if (data.thongBaoGanNhat.isEmpty)
            const InfoCard(
              child: EmptyState(
                message: 'Chưa có thông báo nào từ lớp học.',
                icon: Icons.notifications_none,
              ),
            )
          else
            for (final item in data.thongBaoGanNhat)
              _buildNoticeCard(item),
          SectionTitle(
            'Tin tức & sự kiện',
            action: TextButton(
              onPressed: () => widget.onOpenSection(LmsSection.news),
              child: const Text('Xem tất cả'),
            ),
          ),
          if (data.tinTucGanNhat.isEmpty)
            const InfoCard(
              child: EmptyState(
                message: 'Chưa có tin tức nào được đăng.',
                icon: Icons.newspaper_outlined,
              ),
            )
          else
            AutoGrid(
              minItemWidth: 290,
              maxColumns: 3,
              children: [
                for (final item in data.tinTucGanNhat)
                  NewsCard(
                    item: item,
                    onTap: () => widget.onOpenNews(item.id),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          InfoCard(
            onTap: () => openLearningLink(context, '/quy-dinh-hoc-vu.html'),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const IconBadge(
                  icon: Icons.gavel_outlined,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quy định học vụ & hướng dẫn học tập',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Quy định về điểm danh, nghỉ học, bảo lưu và học phí.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.open_in_new,
                  size: 18,
                  color: AppTheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(DashboardData data) {
    final user = Session.user;
    final name = data.hocVien?.hoTen ?? user?.hoTen ?? 'Học viên';
    final username = data.hocVien?.tenDangNhap ?? user?.tenDangNhap ?? '';
    final initial = name.trim().isEmpty ? 'HV' : name.trim()[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryDark, AppTheme.primaryLight],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.accent.withValues(alpha: 0.9),
                width: 1.6,
              ),
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Xin chào,',
                  style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 12.5),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: Color(0xCCFFFFFF),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${formatDayHeading(DateTime.now())}'
                        '${username.isEmpty ? '' : ' • @$username'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.school_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(DashboardData data) {
    final tk = data.thongKe;
    final conNo = tk.hocPhiConNo > 0;
    final chuaDoc = tk.soThongBaoChuaDoc;
    return AutoGrid(
      minItemWidth: 158,
      maxColumns: 7,
      spacing: 10,
      runSpacing: 10,
      children: [
        StatCard(
          label: 'Lớp đang học',
          value: '${tk.soLopDangHoc}',
          icon: Icons.class_outlined,
          color: AppTheme.primary,
          background: AppTheme.soft,
          onTap: () => widget.onOpenSection(LmsSection.courses),
        ),
        StatCard(
          label: 'Chuyên cần',
          value: '${tk.tyLeChuyenCan.toStringAsFixed(1)}%',
          icon: Icons.fact_check_outlined,
          color: AppTheme.success,
          background: const Color(0xFFE8F7EE),
          onTap: () => widget.onOpenSection(LmsSection.grades),
        ),
        StatCard(
          label: 'Điểm trung bình',
          value: tk.diemTrungBinh == null
              ? '--'
              : tk.diemTrungBinh!.toStringAsFixed(1),
          icon: Icons.workspace_premium_outlined,
          color: const Color(0xFF6D28D9),
          background: const Color(0xFFF3EEFD),
          onTap: () => widget.onOpenSection(LmsSection.grades),
        ),
        StatCard(
          label: 'Bài tập chưa nộp',
          value: '${tk.baiTapChuaNop}',
          icon: Icons.assignment_outlined,
          color: tk.baiTapChuaNop > 0 ? AppTheme.warning : AppTheme.success,
          background: tk.baiTapChuaNop > 0
              ? const Color(0xFFFEF4E2)
              : const Color(0xFFE8F7EE),
          onTap: () => widget.onOpenSection(LmsSection.assignments),
        ),
        StatCard(
          label: 'Điểm bài tập TB',
          value: tk.diemBaiTapTb == null
              ? '--'
              : tk.diemBaiTapTb!.toStringAsFixed(1),
          icon: Icons.fact_check_outlined,
          color: const Color(0xFF0891B2),
          background: const Color(0xFFE3F5F9),
          onTap: () => widget.onOpenSection(LmsSection.assignments),
        ),
        StatCard(
          label: 'Học phí',
          value: conNo ? formatCompactMoney(tk.hocPhiConNo) : 'Đã hoàn tất',
          icon: Icons.account_balance_wallet_outlined,
          color: conNo ? AppTheme.warning : AppTheme.success,
          background:
              conNo ? const Color(0xFFFEF4E2) : const Color(0xFFE8F7EE),
          onTap: () => widget.onOpenSection(LmsSection.tuition),
        ),
        StatCard(
          label: 'Thông báo chưa đọc',
          value: '$chuaDoc',
          icon: chuaDoc > 0
              ? Icons.notifications_active_outlined
              : Icons.notifications_none,
          color: chuaDoc > 0 ? const Color(0xFF0891B2) : AppTheme.success,
          background: chuaDoc > 0
              ? const Color(0xFFE3F5F9)
              : const Color(0xFFE8F7EE),
          onTap: _openNotices,
        ),
      ],
    );
  }

  Widget _buildQuickAccess(DashboardData data) {
    final tk = data.thongKe;
    final tiles = <Widget>[
      FeatureTile(
        icon: Icons.menu_book_outlined,
        title: 'Tài liệu',
        subtitle: 'Giáo trình, bài đọc',
        color: AppTheme.primary,
        onTap: () => widget.onOpenSection(LmsSection.materials),
      ),
      FeatureTile(
        icon: Icons.assignment_outlined,
        title: 'Bài tập',
        subtitle: tk.baiTapChuaNop > 0
            ? '${tk.baiTapChuaNop} bài chưa nộp'
            : 'Không còn bài chưa nộp',
        color: const Color(0xFFDB2777),
        onTap: () => widget.onOpenSection(LmsSection.assignments),
      ),
      FeatureTile(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Học phí',
        subtitle: tk.hocPhiConNo > 0 ? 'Còn nợ học phí' : 'Đã hoàn tất học phí',
        color: AppTheme.warning,
        onTap: () => widget.onOpenSection(LmsSection.tuition),
      ),
      FeatureTile(
        icon: Icons.school_outlined,
        title: 'Khóa học',
        subtitle: 'Lớp sắp khai giảng',
        color: const Color(0xFF0E7490),
        onTap: () => widget.onOpenSection(LmsSection.courses),
      ),
      FeatureTile(
        icon: Icons.newspaper_outlined,
        title: 'Tin tức',
        subtitle: '${tk.soTinTuc} tin mới',
        color: const Color(0xFF6D28D9),
        onTap: () => widget.onOpenSection(LmsSection.news),
      ),
      FeatureTile(
        icon: Icons.support_agent_outlined,
        title: 'Hỗ trợ',
        subtitle: 'Gửi yêu cầu, góp ý',
        color: AppTheme.success,
        onTap: () => widget.onOpenSection(LmsSection.support),
      ),
    ];
    return AutoGrid(
      minItemWidth: 150,
      maxColumns: 6,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final tile in tiles) SizedBox(height: 112, child: tile),
      ],
    );
  }

  Widget _buildUpcoming(DashboardData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Buổi học sắp tới',
          action: TextButton(
            onPressed: () => widget.onOpenSection(LmsSection.schedule),
            child: const Text('Lịch học'),
          ),
        ),
        if (data.buoiSapToi.isEmpty)
          const InfoCard(
            child: EmptyState(
              message: 'Không có buổi học nào sắp diễn ra.',
              icon: Icons.event_available_outlined,
            ),
          )
        else
          for (final item in data.buoiSapToi) _buildSessionTile(item),
      ],
    );
  }

  Widget _buildSessionTile(SessionItem item) {
    final date = item.ngayDate;
    final time = item.timeRange;
    return InfoCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      onTap: item.lopId > 0 ? () => widget.onOpenClass(item.lopId) : null,
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  date != null ? date.day.toString().padLeft(2, '0') : '--',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                  ),
                ),
                Text(
                  date != null ? 'Thg ${date.month}' : '',
                  style: const TextStyle(
                    color: Color(0xDDFFFFFF),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.tenKhoaHoc,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${date != null ? weekdayName(date.weekday) : ''}'
                  '${time.isEmpty ? '' : ' • $time'} • Buổi ${item.soThuTu}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.maLop} • Phòng ${item.tenPhong} • ${item.tenGiaoVien}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
        ],
      ),
    );
  }

  Widget _buildDeadlines(DashboardData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Bài tập sắp hết hạn',
          action: TextButton(
            onPressed: () => widget.onOpenSection(LmsSection.assignments),
            child: const Text('Tất cả'),
          ),
        ),
        if (data.baiTapSapHetHan.isEmpty)
          const InfoCard(
            child: EmptyState(
              message: 'Không có bài tập nào đang mở.',
              icon: Icons.assignment_turned_in_outlined,
            ),
          )
        else
          for (final item in data.baiTapSapHetHan)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AssignmentCard(
                item: item,
                onTap: () => widget.onOpenAssignment(item.id),
              ),
            ),
      ],
    );
  }

  Widget _buildNoticeCard(NoticeItem item) {
    final unread = !item.daDoc;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: unread
              ? AppTheme.accent.withValues(alpha: 0.85)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InfoCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(12),
        onTap: () => _openNotice(item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(
              icon: unread
                  ? Icons.mark_email_unread_outlined
                  : Icons.mark_email_read_outlined,
              color: unread
                  ? const Color(0xFF0891B2)
                  : AppTheme.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.tieuDe,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                unread ? FontWeight.w800 : FontWeight.w600,
                            color: const Color(0xFF111827),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(
                        label: unread ? 'Mới' : 'Đã đọc',
                        color: unread
                            ? const Color(0xFF0891B2)
                            : AppTheme.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.maLop} • ${item.tenKhoaHoc} • ${formatDateTime(item.dangLuc)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.noiDung,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
