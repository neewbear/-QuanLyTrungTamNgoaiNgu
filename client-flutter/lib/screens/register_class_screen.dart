import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/cancel_request.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'class_detail_screen.dart';

/// Màn Đăng ký học phần của học viên:
/// - Tab "Đăng ký lớp mới": lớp sắp khai giảng kèm ràng buộc đăng ký từ máy chủ.
/// - Tab "Lớp đã đăng ký": lớp đang theo học, tình trạng học phí và gửi yêu cầu
///   hủy đăng ký kèm lý do (trung tâm duyệt mới thực sự hủy).
class RegisterClassScreen extends StatefulWidget {
  const RegisterClassScreen({super.key});

  @override
  State<RegisterClassScreen> createState() => _RegisterClassScreenState();
}

class _RegisterClassScreenState extends State<RegisterClassScreen> {
  List<OpenClass> _items = [];
  List<MyClass> _myClasses = [];
  List<YeuCauHuyDangKy> _requests = [];
  bool _loading = true;
  bool _reloading = false;
  String? _error;
  int _tab = 0;
  int? _registeringId;
  int? _cancellingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final first = _items.isEmpty && _myClasses.isEmpty && _requests.isEmpty;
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
        ApiClient.get('/client/lop-con-cho'),
        ApiClient.get('/client/lop-cua-toi?trang_thai=dang_hoc'),
        ApiClient.getYeuCauHuyDangKy(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = (results[0] as List<dynamic>)
            .map((e) => OpenClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _myClasses = (results[1] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
        _requests = (results[2] as List<dynamic>)
            .map((e) => YeuCauHuyDangKy.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
        _reloading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = e.unauthorized
          ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
          : e.message;
      _handleLoadError(message, first);
    } catch (_) {
      if (!mounted) return;
      _handleLoadError(
        'Không tải được dữ liệu đăng ký học phần. Vui lòng thử lại.',
        first,
      );
    }
  }

  void _handleLoadError(String message, bool first) {
    if (first) {
      setState(() {
        _error = message;
        _loading = false;
        _reloading = false;
      });
      return;
    }
    setState(() => _reloading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _daBatDau(OpenClass item) {
    final raw = (item.batDauLop ?? item.khaiGiang ?? '').trim();
    if (raw.isEmpty) return false;
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    return dt != null && !dt.isAfter(DateTime.now());
  }

  bool _isClosed(OpenClass item) =>
      item.trangThai == 'DA_KET_THUC' ||
      item.trangThai == 'HUY' ||
      _daBatDau(item);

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
          'Bạn có thể gửi yêu cầu hủy đăng ký kèm lý do tại tab "Lớp đã đăng ký"; '
          'đăng ký chỉ bị hủy sau khi trung tâm duyệt.',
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
            label: 'Xem lớp đã đăng ký',
            onPressed: () {
              if (mounted) setState(() => _tab = 1);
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
      // Lớp có thể vừa khai giảng / đổi trạng thái → đồng bộ lại danh sách.
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _registeringId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng ký thất bại. Vui lòng thử lại.')),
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

  Future<void> _openClass(int lopId) async {
    if (lopId <= 0) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ClassDetailScreen(lopId: lopId)),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng ký học phần'),
        actions: [
          IconButton(
            onPressed: _reloading ? null : _load,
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
    if (_error != null &&
        _items.isEmpty &&
        _myClasses.isEmpty &&
        _requests.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }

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
                      icon: Icons.app_registration_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Đăng ký học phần',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Đăng ký lớp sắp khai giảng & gửi yêu cầu hủy đăng ký kèm lý do.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Wrap(
                  children: [
                    ChoicePill(
                      label: 'Đăng ký lớp mới',
                      icon: Icons.add_circle_outline,
                      selected: _tab == 0,
                      count: _items.length,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    ChoicePill(
                      label: 'Lớp đã đăng ký',
                      icon: Icons.assignment_turned_in_outlined,
                      selected: _tab == 1,
                      count: _myClasses.length,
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
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(minHeight: 2.5),
            ),
          const SizedBox(height: 4),
          if (_tab == 0) ..._buildRegisterTab() else ..._buildEnrolledTab(),
        ],
      ),
    );
  }

  // -------------------------- TAB ĐĂNG KÝ LỚP MỚI --------------------------

  List<Widget> _buildRegisterTab() {
    return [
      const SoftBanner(
        icon: Icons.info_outline,
        color: AppTheme.primary,
        text: 'Chỉ hiển thị các lớp chưa khai giảng theo thời gian thực. Đăng ký chỉ ghi nhận học phí cần thanh toán; khi trung tâm thu tiền và lập phiếu thu, học phí mới hoàn tất.',
      ),
      const SizedBox(height: 10),
      if (_items.isEmpty)
        const InfoCard(
          child: EmptyState(
            message: 'Hiện không có lớp nào sắp khai giảng.',
            icon: Icons.event_available_outlined,
          ),
        )
      else
        AutoGrid(
          minItemWidth: 320,
          maxColumns: 2,
          children: [for (final item in _items) _buildCard(item)],
        ),
    ];
  }

  Widget _buildCard(OpenClass item) {
    final busy = _registeringId == item.lopId;
    final locked = _registeringId != null;
    final closed = _isClosed(item);
    final started = _daBatDau(item);
    final full = item.hetCho && !started;
    final conflict = item.trungLich;
    final disabled = busy || locked || closed || full || conflict;
    String statusLabel;
    Color statusColor;
    if (conflict) {
      statusLabel = 'Trùng lịch học';
      statusColor = AppTheme.danger;
    } else if (started) {
      statusLabel = 'Đã bắt đầu';
      statusColor = AppTheme.danger;
    } else if (closed) {
      statusLabel = classStatusLabel(item.trangThai);
      statusColor = AppTheme.danger;
    } else if (full) {
      statusLabel = 'Hết chỗ';
      statusColor = AppTheme.danger;
    } else {
      statusLabel = classStatusLabel(
        item.trangThai.isEmpty ? 'SAP_KHAI_GIANG' : item.trangThai,
      );
      statusColor = classStatusColor(
        item.trangThai.isEmpty ? 'SAP_KHAI_GIANG' : item.trangThai,
      );
    }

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
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
            ),
          ),
          if ((item.moTa ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.moTa!.trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const Divider(height: 20),
          LabelValue(label: 'Khai giảng', value: formatDate(item.khaiGiang)),
          LabelValue(
            label: 'Kết thúc dự kiến',
            value: formatDate(item.beGiang),
          ),
          LabelValue(
            label: 'Số buổi',
            value: item.soBuoi > 0 ? '${item.soBuoi} buổi' : '--',
          ),
          LabelValue(label: 'Lịch học', value: _scheduleText(item)),
          LabelValue(label: 'Giáo viên', value: item.tenGiaoVien),
          LabelValue(label: 'Phòng học', value: item.tenPhong),
          LabelValue(
            label: 'Sĩ số',
            value:
                'Còn ${item.conCho < 0 ? 0 : item.conCho}/${item.siSoToiDa} chỗ trống',
          ),
          LabelValue(label: 'Học phí', value: formatMoney(item.hocPhi)),
          if (conflict) ...[
            const SizedBox(height: 6),
            SoftBanner(
              icon: Icons.warning_amber_rounded,
              color: AppTheme.danger,
              text:
                  'Trùng lịch học với lớp ${item.trungLichMa} đang học/bảo lưu — không thể đăng ký lớp này.',
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'Học phí thanh toán tại trung tâm sau khi đăng ký.',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: disabled ? null : () => _register(item),
              icon: busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.add_circle_outline, size: 18),
              label: Text(
                busy
                    ? 'Đang đăng ký...'
                    : conflict
                    ? 'Trùng lịch học'
                    : started
                    ? 'Lớp đã bắt đầu'
                    : closed
                    ? 'Lớp đã đóng'
                    : full
                    ? 'Lớp đã đủ sĩ số'
                    : 'Đăng ký lớp này',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------- TAB LỚP ĐÃ ĐĂNG KÝ --------------------------

  List<Widget> _buildEnrolledTab() {
    final approvedHistory = _requests
        .where((r) => r.daDuyet)
        .toList(growable: false);
    return [
      const SoftBanner(
        icon: Icons.info_outline,
        color: AppTheme.primary,
        text: 'Muốn hủy lớp đã đăng ký? Gửi yêu cầu kèm lý do để trung tâm duyệt. Đăng ký chỉ thực sự bị hủy sau khi được duyệt; hủy trước khai giảng sẽ được hoàn lại toàn bộ học phí đã đóng.',
      ),
      const SizedBox(height: 10),
      if (_myClasses.isEmpty)
        InfoCard(
          child: EmptyState(
            message: 'Bạn chưa đăng ký lớp nào đang theo học.',
            icon: Icons.school_outlined,
            action: OutlinedButton.icon(
              onPressed: () => setState(() => _tab = 0),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Đăng ký lớp mới'),
            ),
          ),
        )
      else
        AutoGrid(
          minItemWidth: 320,
          maxColumns: 2,
          children: [for (final item in _myClasses) _buildEnrolledCard(item)],
        ),
      if (approvedHistory.isNotEmpty) ...[
        const SectionTitle('Lịch sử hủy đăng ký đã duyệt'),
        for (final item in approvedHistory) _buildHistoryCard(item),
      ],
    ];
  }

  Widget _buildEnrolledCard(MyClass item) {
    final hasRequest =
        item.yeuCauHuyTrangThai != null && item.yeuCauHuyTrangThai!.isNotEmpty;
    final busy = _cancellingId == item.ghiDanhId;
    final locked = _cancellingId != null;
    final tuitionColor = classTuitionColor(item);
    return InfoCard(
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
              StatusChip(
                label: classStatusLabel(item.trangThaiLop),
                color: classStatusColor(item.trangThaiLop),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.tenKhoaHoc}'
            '${(item.trinhDo ?? '').isNotEmpty ? ' • ${item.trinhDo}' : ''}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusChip(label: classTuitionLabel(item), color: tuitionColor),
              if (item.ngayGhiDanh != null && item.ngayGhiDanh!.isNotEmpty)
                StatusChip(
                  label: 'Đăng ký ${formatDate(item.ngayGhiDanh)}',
                  color: AppTheme.textSecondary,
                ),
            ],
          ),
          if (item.biKhoaHocPhi) ...[
            const SizedBox(height: 8),
            const SoftBanner(
              icon: Icons.lock_outline,
              color: AppTheme.danger,
              text:
                  'Lớp đã bắt đầu nhưng chưa hoàn tất học phí — bạn chưa đủ điều kiện học (không thể điểm danh, xem tài liệu, nộp bài tập) cho tới khi trung tâm ghi nhận đủ học phí.',
            ),
          ],
          const Divider(height: 20),
          LabelValue(
            label: 'Khai giảng',
            value: formatDate(item.khaiGiang ?? item.batDauLop),
          ),
          LabelValue(
            label: 'Giáo viên • Phòng',
            value: '${item.tenGiaoVien} • ${item.tenPhong}',
          ),
          LabelValue(label: 'Học phí', value: formatMoney(item.hocPhi)),
          LabelValue(label: 'Đã thanh toán', value: formatMoney(item.daDong)),
          LabelValue(
            label: 'Còn phải đóng',
            value: item.daThanhToanDuHocPhi ? '0 đ' : formatMoney(item.conNo),
          ),
          if (hasRequest)
            MyClassCancelStatus(
              item: item,
              margin: const EdgeInsets.only(top: 10),
            ),
          if (item.coTheYeuCauHuy) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: locked ? null : () => _requestCancel(item),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                  side: BorderSide(
                    color: AppTheme.danger.withValues(alpha: 0.55),
                  ),
                  minimumSize: const Size.fromHeight(44),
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
            ),
            const SizedBox(height: 4),
            const Text(
              'Cần trung tâm duyệt trước khi đăng ký bị hủy.',
              style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ] else if (!hasRequest) ...[
            const SizedBox(height: 10),
            SoftBanner(
              icon: Icons.lock_clock_outlined,
              color: AppTheme.textSecondary,
              text: item.daHoanThanh
                  ? 'Lớp đã hoàn thành.'
                  : item.daKhaiGiang
                  ? 'Lớp đã khai giảng — không thể hủy đăng ký.'
                  : 'Lớp không còn đủ điều kiện hủy đăng ký.',
            ),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _openClass(item.lopId),
              icon: const Icon(Icons.chevron_right, size: 18),
              iconAlignment: IconAlignment.end,
              label: const Text('Xem chi tiết lớp'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(YeuCauHuyDangKy item) {
    return InfoCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.maLop} • ${item.tenKhoaHoc}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
              ),
              StatusChip(
                label: cancelRequestStatusLabel(item.trangThai),
                color: cancelRequestStatusColor(item.trangThai),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CancelRequestBanner(
            trangThai: item.trangThai,
            lyDo: item.lyDo,
            phanHoi: item.phanHoi,
            ngayTao: item.ngayTao,
            ngayXuLy: item.ngayXuLy,
            hoanHocPhi: item.hoanHocPhi,
          ),
        ],
      ),
    );
  }
}
