import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'assignment_detail_screen.dart';
import 'assignments_screen.dart';
import 'attendance_screen.dart';
import 'class_detail_screen.dart';
import 'courses_screen.dart';
import 'grades_screen.dart';
import 'materials_screen.dart';
import 'news_detail_screen.dart';
import 'news_screen.dart';
import 'notices_screen.dart';
import 'profile_screen.dart';
import 'register_class_screen.dart';
import 'schedule_screen.dart';
import 'support_screen.dart';
import 'tuition_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      HomeTab(onOpenTab: (index) => setState(() => _index = index)),
      const ScheduleScreen(),
      const GradesScreen(embedded: true),
      const ProfileScreen(embedded: true),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Lịch học',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Điểm số',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  final ValueChanged<int> onOpenTab;

  const HomeTab({super.key, required this.onOpenTab});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  StudentProfile? _profile;
  List<MyClass> _classes = [];
  List<AttendanceItem> _attendance = [];
  List<DebtItem> _debts = [];
  List<NoticeItem> _latestNotices = [];
  int _unreadNotices = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/ho-so'),
        ApiClient.get('/client/lop-cua-toi'),
        ApiClient.get('/client/chuyen-can'),
        ApiClient.get('/client/cong-no'),
        ApiClient.get('/client/thong-bao?trang_thai=chua_doc'),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = StudentProfile.fromJson(results[0] as Map<String, dynamic>);
        _classes = (results[1] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _attendance = (results[2] as List<dynamic>)
            .map((e) => AttendanceItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _debts = (results[3] as List<dynamic>)
            .map((e) => DebtItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _latestNotices = (results[4] as List<dynamic>? ?? const [])
            .map((e) => NoticeItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _unreadNotices = _latestNotices.length;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.unauthorized
            ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng xuất và đăng nhập lại.'
            : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được dữ liệu. Vui lòng thử lại.';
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

  Future<void> _openRegisterClass() async {
    // Màn Đăng ký học phần có thể đăng ký lớp mới hoặc gửi yêu cầu hủy → tải lại tổng quan.
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterClassScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _openClass(int lopId) async {
    if (lopId <= 0) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClassDetailScreen(lopId: lopId)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openAssignment(int baiTapId) async {
    if (baiTapId <= 0) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentDetailScreen(baiTapId: baiTapId),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openNews(int newsId) async {
    if (newsId <= 0) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NewsDetailScreen(newsId: newsId)),
    );
  }

  Future<void> _openModule(String title, WidgetBuilder builder) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (routeContext) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: builder(routeContext),
        ),
      ),
    );
    if (mounted) await _load();
  }

  double? get _attendanceRate {
    final attendedItems = _attendance.where((e) => e.tongBuoi > 0).toList();
    final total = attendedItems.fold<int>(
      0,
      (sum, item) => sum + item.tongBuoi,
    );
    final attended = attendedItems.fold<int>(
      0,
      (sum, item) => sum + item.coMat,
    );
    if (total == 0) return null;
    return attended * 100 / total;
  }

  double get _totalDebt =>
      _debts.fold<double>(0, (sum, item) => sum + item.conNo);

  @override
  Widget build(BuildContext context) {
    final user = Session.user;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildHeader(user),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: InfoCard(
                child: ErrorState(message: _error!, onRetry: _load),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              label: 'Lớp đang học',
                              value: '${_classes.length}',
                              icon: Icons.class_outlined,
                              color: AppTheme.primary,
                              background: AppTheme.soft,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatCard(
                              label: 'Chuyên cần',
                              value: _attendanceRate == null
                                  ? '--'
                                  : '${_attendanceRate!.toStringAsFixed(0)}%',
                              icon: Icons.fact_check_outlined,
                              color: AppTheme.success,
                              background: const Color(0xFFE8F7EE),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatCard(
                              label: 'Còn nợ',
                              value: formatCompactMoney(_totalDebt),
                              icon: Icons.account_balance_wallet_outlined,
                              color: _totalDebt > 0
                                  ? AppTheme.warning
                                  : AppTheme.success,
                              background: _totalDebt > 0
                                  ? const Color(0xFFFEF4E2)
                                  : const Color(0xFFE8F7EE),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_classes.any((c) => c.biKhoaHocPhi)) ...[
                        const SoftBanner(
                          icon: Icons.lock_outline,
                          color: AppTheme.danger,
                          text:
                              'Có lớp đã bắt đầu nhưng chưa hoàn tất học phí — bạn chưa đủ điều kiện học (không xem được tài liệu, nộp bài tập, điểm danh) cho tới khi đóng đủ học phí.',
                        ),
                        const SizedBox(height: 14),
                      ],
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: AspectRatio(
                              aspectRatio: 3,
                              child: Image.network(
                                '${Session.baseUrl}/banner-trung-tam.jpg',
                                width: double.infinity,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  final total = progress.expectedTotalBytes;
                                  return Container(
                                    color: AppTheme.soft,
                                    alignment: Alignment.center,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      value: total == null
                                          ? null
                                          : progress.cumulativeBytesLoaded /
                                                total,
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: AppTheme.soft,
                                      alignment: Alignment.center,
                                      child: const Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.image_not_supported_outlined,
                                            color: AppTheme.primary,
                                            size: 30,
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'Không tải được ảnh minh họa trung tâm',
                                            style: TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_latestNotices.isNotEmpty) _buildLatestNoticeCard(),
                      SectionTitle(
                        'Lớp đang học',
                        action: TextButton(
                          onPressed: () => widget.onOpenTab(1),
                          child: const Text('Lịch học'),
                        ),
                      ),
                      if (_classes.isEmpty)
                        const InfoCard(
                          child: EmptyState(
                            message: 'Bạn chưa ghi danh lớp học nào.',
                            icon: Icons.school_outlined,
                          ),
                        )
                      else
                        SizedBox(
                          height: 154,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _classes.length,
                            itemBuilder: (context, index) =>
                                _buildClassCard(_classes[index]),
                          ),
                        ),
                      const SectionTitle('Chức năng'),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: [
                          FeatureTile(
                            icon: Icons.calendar_month_outlined,
                            title: 'Lịch học',
                            subtitle: 'Lịch cố định & buổi tới',
                            color: AppTheme.primary,
                            onTap: () => widget.onOpenTab(1),
                          ),
                          FeatureTile(
                            icon: Icons.workspace_premium_outlined,
                            title: 'Điểm số',
                            subtitle: 'Điểm đã công bố',
                            color: const Color(0xFF6D28D9),
                            onTap: () => widget.onOpenTab(2),
                          ),
                          FeatureTile(
                            icon: Icons.fact_check_outlined,
                            title: 'Chuyên cần',
                            subtitle: 'Tỷ lệ vắng theo lớp',
                            color: AppTheme.success,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AttendanceScreen(),
                                ),
                              );
                              if (mounted) await _load();
                            },
                          ),
                          FeatureTile(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Học phí',
                            subtitle: 'Công nợ & lịch sử',
                            color: AppTheme.warning,
                            onTap: () => _openModule(
                              'Học phí',
                              (_) => const TuitionScreen(embedded: true),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.notifications_none,
                            title: 'Thông báo',
                            subtitle: 'Tin từ lớp học',
                            color: const Color(0xFF0891B2),
                            onTap: _openNotices,
                          ),
                          FeatureTile(
                            icon: Icons.add_circle_outline,
                            title: 'Đăng ký học phần',
                            subtitle: 'Đăng ký lớp & yêu cầu hủy',
                            color: const Color(0xFFDB2777),
                            onTap: _openRegisterClass,
                          ),
                          FeatureTile(
                            icon: Icons.school_outlined,
                            title: 'Khóa học',
                            subtitle: 'Khóa học & lớp của tôi',
                            color: const Color(0xFF0E7490),
                            onTap: () => _openModule(
                              'Khóa học',
                              (_) => CoursesScreen(onOpenClass: _openClass),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.menu_book_outlined,
                            title: 'Tài liệu',
                            subtitle: 'Giáo trình, bài đọc',
                            color: AppTheme.primary,
                            onTap: () => _openModule(
                              'Tài liệu',
                              (_) => const MaterialsScreen(),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.assignment_outlined,
                            title: 'Bài tập',
                            subtitle: 'Nộp bài & kết quả',
                            color: const Color(0xFFB45309),
                            onTap: () => _openModule(
                              'Bài tập',
                              (_) => AssignmentsScreen(
                                onOpenAssignment: _openAssignment,
                              ),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.newspaper_outlined,
                            title: 'Tin tức',
                            subtitle: 'Sự kiện trung tâm',
                            color: const Color(0xFF6D28D9),
                            onTap: () => _openModule(
                              'Tin tức',
                              (_) => NewsScreen(onOpenNews: _openNews),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.support_agent_outlined,
                            title: 'Hỗ trợ',
                            subtitle: 'Gửi yêu cầu, góp ý',
                            color: AppTheme.success,
                            onTap: () => _openModule(
                              'Hỗ trợ',
                              (_) => const SupportScreen(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppUser? user) {
    final name = _profile?.hoTen ?? user?.hoTen ?? 'Học viên';
    final initial = name.trim().isEmpty ? 'HV' : name.trim()[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryDark, AppTheme.primaryLight],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          Positioned(right: -34, top: -42, child: _headerRing(126, 0.10)),
          Positioned(right: 48, bottom: -66, child: _headerRing(112, 0.06)),
          Positioned(
            right: 104,
            top: 22,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.75),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Row(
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
                  radius: 24,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Xin chào,',
                      style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${user?.roleLabel ?? 'Học viên'} • @${user?.tenDangNhap ?? ''}',
                      style: const TextStyle(
                        color: Color(0xCCFFFFFF),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _buildNotificationButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLatestNoticeCard() {
    final latest = _latestNotices.first;
    final meta = [
      if (latest.maLop.isNotEmpty) latest.maLop,
      if (latest.tenKhoaHoc.isNotEmpty) latest.tenKhoaHoc,
      if (latest.dangLuc != null && latest.dangLuc!.isNotEmpty)
        formatDateTime(latest.dangLuc),
    ].join(' • ');
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: InfoCard(
        onTap: _openNotices,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Thông báo mới',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const Spacer(),
                if (_unreadNotices > 0)
                  StatusChip(
                    label: '$_unreadNotices chưa đọc',
                    color: const Color(0xFFA56A1F),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(
                  icon: Icons.campaign_outlined,
                  color: AppTheme.primary,
                  size: 38,
                  iconSize: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latest.tieuDe,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          color: Color(0xFF111827),
                        ),
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      if (latest.noiDung.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          latest.noiDung.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _unreadNotices > 1
                      ? 'Xem tất cả $_unreadNotices thông báo'
                      : 'Xem thông báo',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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
      ),
    );
  }

  Widget _headerRing(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha * 0.55),
        border: Border.all(
          color: Colors.white.withValues(alpha: alpha + 0.06),
          width: 1.4,
        ),
      ),
    );
  }

  Widget _buildNotificationButton() {
    final count = _unreadNotices;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: _openNotices,
          tooltip: count > 0 ? 'Thông báo ($count chưa đọc)' : 'Thông báo',
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
          ),
        ),
        if (count > 0)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: BoxDecoration(
                color: AppTheme.danger,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.primaryDark, width: 1.5),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildClassCard(MyClass item) {
    final percent = item.progressPercent;
    final statusLabel = item.biKhoaHocPhi
        ? 'Chưa đủ ĐK học'
        : item.trangThaiLop.isNotEmpty
        ? classStatusLabel(item.trangThaiLop)
        : enrollmentStatusLabel(item.trangThai);
    final statusColor = item.biKhoaHocPhi
        ? AppTheme.danger
        : item.trangThaiLop.isNotEmpty
        ? classStatusColor(item.trangThaiLop)
        : AppTheme.success;
    final info = languageInfoForClassCode(item.maLop);
    return Container(
      width: 260,
      margin: const EdgeInsets.only(right: 10),
      child: InfoCard(
        padding: const EdgeInsets.all(14),
        onTap: () => _openClass(item.lopId),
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
                StatusChip(label: statusLabel, color: statusColor),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.tenKhoaHoc,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              'GV: ${item.tenGiaoVien}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Phòng: ${item.tenPhong}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: item.progress,
                minHeight: 6,
                backgroundColor: const Color(0xFFE5E7EB),
                color: info.color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.biKhoaHocPhi
                  ? 'Nợ ${formatCompactMoney(item.conNo)} • Chưa đủ điều kiện học'
                  : 'Đã học ${item.daHoc}/${item.tongBuoi} buổi ($percent%)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: item.biKhoaHocPhi
                    ? FontWeight.w700
                    : FontWeight.normal,
                color: item.biKhoaHocPhi
                    ? AppTheme.danger
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
