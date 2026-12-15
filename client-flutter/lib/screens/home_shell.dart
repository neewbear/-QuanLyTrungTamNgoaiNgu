import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../widgets/common.dart';
import 'attendance_screen.dart';
import 'grades_screen.dart';
import 'notices_screen.dart';
import 'profile_screen.dart';
import 'register_class_screen.dart';
import 'schedule_screen.dart';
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
      const GradesScreen(),
      const ProfileScreen(),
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

  Future<void> _openRegisterClass() async {
    // Màn đăng ký trả về true khi đã ghi danh thành công để tổng quan tải lại.
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterClassScreen()),
    );
    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _cancelEnrollment(MyClass item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy đăng ký lớp'),
        content: Text(
          'Hủy đăng ký lớp ${item.maLop} — ${item.tenKhoaHoc}?\n'
          'Bạn có thể hoàn tác ngay sau khi hủy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Hủy đăng ký'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ApiClient.delete('/client/dang-ky/${item.ghiDanhId}');
      if (!mounted) return;
      setState(() {
        _classes.removeWhere((row) => row.ghiDanhId == item.ghiDanhId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã hủy đăng ký lớp ${item.maLop}'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => _undoCancel(item),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không hủy được đăng ký. Vui lòng thử lại.'),
        ),
      );
    }
  }

  Future<void> _undoCancel(MyClass item) async {
    try {
      await ApiClient.post('/client/dang-ky', {'lop_id': item.lopId});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã khôi phục đăng ký lớp ${item.maLop}')),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không hoàn tác được: ${e.message}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không hoàn tác được. Vui lòng thử lại.')),
      );
    }
  }

  double get _attendanceRate {
    final total = _attendance.fold<int>(0, (sum, item) => sum + item.tongBuoi);
    final attended = _attendance.fold<int>(0, (sum, item) => sum + item.coMat);
    if (total == 0) return 0;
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
                              value: '${_attendanceRate.toStringAsFixed(0)}%',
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
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AttendanceScreen(),
                              ),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Học phí',
                            subtitle: 'Công nợ & thanh toán',
                            color: AppTheme.warning,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TuitionScreen(),
                              ),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.notifications_none,
                            title: 'Thông báo',
                            subtitle: 'Tin từ lớp học',
                            color: const Color(0xFF0891B2),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NoticesScreen(),
                              ),
                            ),
                          ),
                          FeatureTile(
                            icon: Icons.add_circle_outline,
                            title: 'Đăng ký lớp',
                            subtitle: 'Lớp còn chỗ',
                            color: const Color(0xFFDB2777),
                            onTap: _openRegisterClass,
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
          IconButton(
            onPressed: _load,
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(MyClass item) {
    final percent = (item.progress * 100).round();
    return Container(
      width: 260,
      margin: const EdgeInsets.only(right: 10),
      child: InfoCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.maLop,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
                StatusChip(
                  label: enrollmentStatusLabel(item.trangThai),
                  color: AppTheme.success,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Tùy chọn lớp học',
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 19),
                  onSelected: (value) {
                    if (value == 'cancel') _cancelEnrollment(item);
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'cancel',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: AppTheme.danger,
                          ),
                          SizedBox(width: 8),
                          Text('Hủy đăng ký'),
                        ],
                      ),
                    ),
                  ],
                ),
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
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Đã học ${item.coMat}/${item.tongBuoi} buổi ($percent%)',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
