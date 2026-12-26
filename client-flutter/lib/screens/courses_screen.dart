import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/cancel_request.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

/// Khóa học & lớp học của học viên:
/// - Tab "Lớp của tôi": lớp đang học / đã hoàn thành, mở chi tiết lớp.
/// - Tab "Khóa học & Đăng ký": khóa học đang tuyển sinh + lớp sắp khai giảng,
///   đăng ký lớp với xác nhận và hiển thị rõ lỗi nghiệp vụ từ máy chủ.
class CoursesScreen extends StatefulWidget {
  final Future<void> Function(int) onOpenClass;

  const CoursesScreen({super.key, required this.onOpenClass});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  List<MyClass> _dangHoc = [];
  List<MyClass> _hoanThanh = [];
  List<CourseOffering> _courses = [];
  List<OpenClass> _openClasses = [];
  bool _loading = true;
  bool _reloading = false;
  String? _error;
  int _tab = 0;
  int _myFilter = 0;
  int? _selectedCourseId;
  int? _registeringId;
  int? _cancellingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final first = _dangHoc.isEmpty && _hoanThanh.isEmpty && _courses.isEmpty;
    setState(() {
      if (first) {
        _loading = true;
      } else {
        _reloading = true;
      }
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/lop-cua-toi?trang_thai=dang_hoc'),
        ApiClient.get('/client/lop-cua-toi?trang_thai=hoan_thanh'),
        ApiClient.get('/client/khoa-hoc'),
        ApiClient.get('/client/lop-con-cho'),
      ]);
      if (!mounted) return;
      setState(() {
        _dangHoc = (results[0] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _hoanThanh = (results[1] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _courses = (results[2] as List<dynamic>)
            .map((e) => CourseOffering.fromJson(e as Map<String, dynamic>))
            .toList();
        _openClasses = (results[3] as List<dynamic>)
            .map((e) => OpenClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
        _reloading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = e.unauthorized
          ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
          : e.message;
      if (first) {
        setState(() {
          _error = message;
          _loading = false;
          _reloading = false;
        });
      } else {
        setState(() => _reloading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (!mounted) return;
      if (first) {
        setState(() {
          _error = 'Không tải được dữ liệu khóa học. Vui lòng thử lại.';
          _loading = false;
          _reloading = false;
        });
      } else {
        setState(() => _reloading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tải được dữ liệu khóa học.')),
        );
      }
    }
  }

  CourseOffering? get _selectedCourse {
    for (final course in _courses) {
      if (course.id == _selectedCourseId) return course;
    }
    return null;
  }

  List<OpenClass> get _filteredOpenClasses {
    final course = _selectedCourse;
    if (course == null) return _openClasses;
    return _openClasses.where((c) => c.tenKhoaHoc == course.ten).toList();
  }

  bool _daBatDau(OpenClass item) {
    final raw = (item.batDauLop ?? item.khaiGiang ?? '').trim();
    if (raw.isEmpty) return false;
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    return dt != null && !dt.isAfter(DateTime.now());
  }

  String _dayShort(int day) {
    switch (day) {
      case 1:
        return 'T2';
      case 2:
        return 'T3';
      case 3:
        return 'T4';
      case 4:
        return 'T5';
      case 5:
        return 'T6';
      case 6:
        return 'T7';
      case 7:
        return 'CN';
      default:
        return '--';
    }
  }

  String _scheduleText(OpenClass item) {
    if (item.lich.isEmpty) return 'Theo lịch trung tâm';
    return item.lich
        .map(
          (s) =>
              '${_dayShort(s.thuTrongTuan)} ${formatTime(s.gioBatDau)}–${formatTime(s.gioKetThuc)}',
        )
        .join(' • ');
  }

  Future<void> _register(OpenClass item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận đăng ký lớp'),
        content: Text(
          'Đăng ký lớp ${item.maLop} — ${item.tenKhoaHoc}?\n\n'
          'Khai giảng: ${formatDate(item.khaiGiang)} • Kết thúc dự kiến: ${formatDate(item.beGiang)}\n'
          'Số buổi: ${item.soBuoi > 0 ? '${item.soBuoi} buổi' : '--'} • Lịch: ${_scheduleText(item)}\n'
          'Giáo viên: ${item.tenGiaoVien} • Phòng ${item.tenPhong}\n'
          'Còn trống: ${item.conCho}/${item.siSoToiDa} chỗ\n'
          'Học phí: ${formatMoney(item.hocPhi)}\n\n'
          'Sau khi đăng ký, học phí được ghi nhận là khoản cần thanh toán tại trung tâm. '
          'Trạng thái "hoàn tất học phí" chỉ hiển thị khi trung tâm thu tiền và lập phiếu thu.\n\n'
          'Bạn có thể gửi yêu cầu hủy đăng ký kèm lý do tại mục Lớp của tôi; '
          'đăng ký chỉ bị hủy sau khi trung tâm duyệt và học phí đã đóng sẽ được hoàn lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Đăng ký'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _registeringId = item.lopId);
    try {
      await ApiClient.post('/client/dang-ky', {'lop_id': item.lopId});
      if (!mounted) return;
      setState(() => _registeringId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã đăng ký lớp ${item.maLop}. Vui lòng thanh toán học phí tại trung tâm.',
          ),
          action: SnackBarAction(
            label: 'Xem lớp của tôi',
            onPressed: () {
              if (!mounted) return;
              setState(() {
                _tab = 0;
                _myFilter = 0;
              });
            },
          ),
        ),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _registeringId = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      // Lớp có thể vừa khai giảng / đổi trạng thái → làm mới danh sách.
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _registeringId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không đăng ký được lớp. Vui lòng thử lại.'),
        ),
      );
    }
  }

  Future<void> _requestCancel(MyClass item) async {
    if (_cancellingId != null) return;
    setState(() => _cancellingId = item.ghiDanhId);
    var ok = false;
    try {
      ok = await guiYeuCauHuyDangKy(context, item: item);
    } finally {
      if (mounted) setState(() => _cancellingId = null);
    }
    if (ok && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          InfoCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconBadge(
                      icon: Icons.school_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Khóa học & lớp học',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Theo dõi lớp đang học và đăng ký lớp sắp khai giảng.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _reloading ? null : _load,
                      tooltip: 'Làm mới',
                      icon: const Icon(Icons.refresh, color: AppTheme.primary),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Wrap(
                  children: [
                    ChoicePill(
                      label: 'Lớp của tôi',
                      icon: Icons.class_outlined,
                      selected: _tab == 0,
                      count: _dangHoc.length + _hoanThanh.length,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    ChoicePill(
                      label: 'Khóa học & Đăng ký',
                      icon: Icons.add_circle_outline,
                      selected: _tab == 1,
                      count: _openClasses.length,
                      color: AppTheme.accent,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_reloading)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator(minHeight: 2.5),
            ),
          const SizedBox(height: 4),
          if (_tab == 0) ..._buildMyClasses() else ..._buildExplore(),
        ],
      ),
    );
  }

  // ------------------------------ LỚP CỦA TÔI ------------------------------

  List<Widget> _buildMyClasses() {
    final list = _myFilter == 0 ? _dangHoc : _hoanThanh;
    return [
      const SizedBox(height: 8),
      Wrap(
        children: [
          ChoicePill(
            label: 'Đang theo học',
            icon: Icons.play_circle_outline,
            selected: _myFilter == 0,
            count: _dangHoc.length,
            onTap: () => setState(() => _myFilter = 0),
          ),
          ChoicePill(
            label: 'Đã hoàn thành',
            icon: Icons.verified_outlined,
            selected: _myFilter == 1,
            count: _hoanThanh.length,
            color: AppTheme.success,
            onTap: () => setState(() => _myFilter = 1),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (list.isEmpty)
        InfoCard(
          child: EmptyState(
            message: _myFilter == 0
                ? 'Bạn chưa có lớp nào đang theo học.'
                : 'Bạn chưa hoàn thành lớp học nào.',
            icon: Icons.school_outlined,
            action: _myFilter == 0
                ? OutlinedButton.icon(
                    onPressed: () => setState(() => _tab = 1),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Đăng ký lớp mới'),
                  )
                : null,
          ),
        )
      else
        AutoGrid(
          minItemWidth: 290,
          maxColumns: 3,
          children: [
            for (final item in list)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClassCard(
                    item: item,
                    onTap: () async {
                      await widget.onOpenClass(item.lopId);
                      if (mounted) await _load();
                    },
                  ),
                  if (_myFilter == 0 && item.dangHoc) _buildCancelPanel(item),
                ],
              ),
          ],
        ),
    ];
  }

  Widget _buildCancelPanel(MyClass item) {
    final hasRequest =
        item.yeuCauHuyTrangThai != null && item.yeuCauHuyTrangThai!.isNotEmpty;
    final busy = _cancellingId == item.ghiDanhId;
    final locked = _cancellingId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasRequest) MyClassCancelStatus(item: item),
        if (item.coTheYeuCauHuy) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: locked ? null : () => _requestCancel(item),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.danger,
              side: BorderSide(color: AppTheme.danger.withValues(alpha: 0.55)),
              minimumSize: const Size.fromHeight(42),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: busy
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline, size: 18),
            label: Text(
              busy
                  ? 'Đang gửi yêu cầu...'
                  : hasRequest
                  ? 'Gửi yêu cầu hủy lại'
                  : 'Yêu cầu hủy đăng ký',
            ),
          ),
        ] else if (!hasRequest) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_clock_outlined,
                  size: 14,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    item.daHoanThanh
                        ? 'Lớp đã hoàn thành.'
                        : item.daKhaiGiang
                        ? 'Lớp đã khai giảng — không thể hủy đăng ký.'
                        : 'Lớp không còn đủ điều kiện hủy đăng ký.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // -------------------------- KHÓA HỌC & ĐĂNG KÝ --------------------------

  List<Widget> _buildExplore() {
    final selected = _selectedCourse;
    final openList = _filteredOpenClasses;
    return [
      SectionTitle(
        'Khóa học đang tuyển sinh',
        action: selected == null
            ? null
            : TextButton(
                onPressed: () => setState(() => _selectedCourseId = null),
                child: const Text('Bỏ chọn'),
              ),
      ),
      if (_courses.isEmpty)
        const InfoCard(
          child: EmptyState(
            message: 'Hiện chưa có khóa học nào mở tuyển sinh.',
            icon: Icons.menu_book_outlined,
          ),
        )
      else
        AutoGrid(
          minItemWidth: 280,
          maxColumns: 3,
          children: [for (final course in _courses) _buildCourseCard(course)],
        ),
      const SizedBox(height: 4),
      SectionTitle(
        selected == null
            ? 'Lớp sắp khai giảng (${openList.length})'
            : 'Lớp sắp khai giảng • ${selected.ten} (${openList.length})',
      ),
      if (openList.isEmpty)
        InfoCard(
          child: EmptyState(
            message: selected == null
                ? 'Hiện chưa có lớp nào sắp khai giảng nhận đăng ký.'
                : 'Khóa học này hiện không còn lớp sắp khai giảng hoặc bạn đã đăng ký hết các lớp đang mở.',
            icon: Icons.event_busy_outlined,
          ),
        )
      else
        AutoGrid(
          minItemWidth: 300,
          maxColumns: 2,
          children: [for (final item in openList) _buildOpenClassCard(item)],
        ),
    ];
  }

  Widget _buildCourseCard(CourseOffering course) {
    final selected = course.id == _selectedCourseId;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppTheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: InfoCard(
        padding: const EdgeInsets.all(14),
        onTap: () =>
            setState(() => _selectedCourseId = selected ? null : course.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(
                  icon: Icons.menu_book_outlined,
                  color: selected ? AppTheme.accent : AppTheme.primary,
                  size: 42,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.ten,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${course.tenMon}'
                        '${(course.trinhDo ?? '').isNotEmpty ? ' • ${course.trinhDo}' : ''}',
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
            if (course.moTa != null && course.moTa!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                course.moTa!.trim(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: Color(0xFF4B5563),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusChip(
                  label: '${course.soLopMo} lớp đang mở',
                  color: AppTheme.success,
                ),
                StatusChip(
                  label: '${course.soBuoi} buổi',
                  color: AppTheme.primary,
                ),
                StatusChip(
                  label: formatMoney(course.hocPhi),
                  color: AppTheme.warning,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Khai giảng gần nhất: ${formatDate(course.khaiGiangGanNhat)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Text(
                  selected ? 'Đang lọc lớp' : 'Xem lớp mở',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppTheme.accent : AppTheme.primary,
                  ),
                ),
                Icon(
                  selected ? Icons.filter_alt : Icons.chevron_right,
                  size: 16,
                  color: selected ? AppTheme.accent : AppTheme.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenClassCard(OpenClass item) {
    final registering = _registeringId == item.lopId;
    final locked = _registeringId != null;
    final started = _daBatDau(item);
    final closed =
        started || item.trangThai == 'DA_KET_THUC' || item.trangThai == 'HUY';
    final full = item.hetCho && !started;
    final conflict = item.trungLich;
    final disabled = locked || closed || full || conflict;
    final statusLabel = conflict
        ? 'Trùng lịch học'
        : started
        ? 'Đã bắt đầu'
        : closed
        ? classStatusLabel(item.trangThai)
        : full
        ? 'Hết chỗ'
        : classStatusLabel(
            item.trangThai.isEmpty ? 'SAP_KHAI_GIANG' : item.trangThai,
          );
    final statusColor = (conflict || started || closed || full)
        ? AppTheme.danger
        : classStatusColor(
            item.trangThai.isEmpty ? 'SAP_KHAI_GIANG' : item.trangThai,
          );
    return InfoCard(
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
              StatusChip(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.tenKhoaHoc}'
            '${(item.trinhDo ?? '').isNotEmpty ? ' • ${item.trinhDo}' : ''}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
            ),
          ),
          if ((item.moTa ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.moTa!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _openClassRow(
            Icons.event_outlined,
            'Khai giảng ${formatDate(item.khaiGiang)} – kết thúc ${formatDate(item.beGiang)}',
          ),
          const SizedBox(height: 5),
          _openClassRow(
            Icons.menu_book_outlined,
            '${item.soBuoi > 0 ? '${item.soBuoi} buổi' : 'Chưa có số buổi'} • Lịch: ${_scheduleText(item)}',
          ),
          const SizedBox(height: 5),
          _openClassRow(
            Icons.person_outline,
            'GV ${item.tenGiaoVien} • Phòng ${item.tenPhong}',
          ),
          const SizedBox(height: 5),
          _openClassRow(
            Icons.groups_outlined,
            'Sĩ số: còn ${item.conCho < 0 ? 0 : item.conCho}/${item.siSoToiDa} chỗ trống',
          ),
          const SizedBox(height: 5),
          _openClassRow(
            Icons.event_available_outlined,
            conflict
                ? 'Trùng lịch học với lớp ${item.trungLichMa} đang học/bảo lưu — không thể đăng ký'
                : started
                ? 'Lớp đã bắt đầu — không nhận đăng ký mới'
                : 'Đăng ký trước giờ khai giảng • Học phí thanh toán tại trung tâm',
            color: conflict ? AppTheme.danger : null,
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Học phí (thanh toán tại trung tâm)',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      formatMoney(item.hocPhi),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: disabled ? null : () => _register(item),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: registering
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle_outline, size: 17),
                label: Text(
                  registering
                      ? 'Đang gửi...'
                      : conflict
                      ? 'Trùng lịch học'
                      : started
                      ? 'Đã bắt đầu'
                      : closed
                      ? 'Lớp đã đóng'
                      : full
                      ? 'Hết chỗ'
                      : 'Đăng ký',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _openClassRow(IconData icon, String text, {Color? color}) {
    final effectiveColor = color ?? AppTheme.textSecondary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: effectiveColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              fontWeight: color == null ? FontWeight.w400 : FontWeight.w600,
              color: color ?? const Color(0xFF374151),
            ),
          ),
        ),
      ],
    );
  }
}
