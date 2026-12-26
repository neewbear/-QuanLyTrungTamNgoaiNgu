import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'class_detail_screen.dart';

/// Học phí của học viên: tình trạng thanh toán theo từng lớp (học phí chỉ hoàn tất
/// khi trung tâm thu tiền và lập phiếu thu) và lịch sử các giao dịch đóng tiền.
class TuitionScreen extends StatefulWidget {
  /// `true` khi nhúng trong HomeShell (không tự bọc Scaffold/AppBar).
  final bool embedded;

  /// Mở chi tiết lớp do HomeShell điều phối; nếu null sẽ tự điều hướng.
  final ValueChanged<int>? onOpenClass;

  const TuitionScreen({super.key, this.embedded = false, this.onOpenClass});

  @override
  State<TuitionScreen> createState() => _TuitionScreenState();
}

class _TuitionScreenState extends State<TuitionScreen> {
  List<DebtItem> _debts = [];
  List<PaymentItem> _payments = [];
  bool _loading = true;
  String? _error;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _debts.isEmpty && _payments.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/cong-no'),
        ApiClient.get('/client/lich-su-dong-tien'),
      ]);
      if (!mounted) return;
      setState(() {
        _debts = (results[0] as List<dynamic>)
            .map((e) => DebtItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _payments = (results[1] as List<dynamic>)
            .map((e) => PaymentItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = e.unauthorized
          ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
          : e.message;
      _handleLoadError(message);
    } catch (_) {
      if (!mounted) return;
      _handleLoadError('Không tải được dữ liệu học phí. Vui lòng thử lại.');
    }
  }

  void _handleLoadError(String message) {
    if (_debts.isEmpty && _payments.isEmpty) {
      setState(() {
        _error = message;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openClass(int lopId) async {
    if (lopId <= 0) return;
    if (widget.onOpenClass != null) {
      widget.onOpenClass!(lopId);
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClassDetailScreen(lopId: lopId)),
    );
    if (changed == true && mounted) await _load();
  }

  double get _totalDebt =>
      _debts.fold<double>(0, (sum, item) => sum + item.conNo);

  double get _totalPaid =>
      _payments.fold<double>(0, (sum, item) => sum + item.soTien);

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Học phí'),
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
    if (_error != null && _debts.isEmpty && _payments.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildSummary(),
          const SizedBox(height: 14),
          Wrap(
            children: [
              ChoicePill(
                label: 'Học phí theo lớp',
                icon: Icons.receipt_long_outlined,
                selected: _tab == 0,
                count: _debts.length,
                onTap: () => setState(() => _tab = 0),
              ),
              ChoicePill(
                label: 'Lịch sử đóng tiền',
                icon: Icons.history,
                selected: _tab == 1,
                count: _payments.length,
                color: AppTheme.success,
                onTap: () => setState(() => _tab = 1),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (_tab == 0) ..._buildDebts() else ..._buildHistory(),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final hasDebt = _totalDebt > 0;
    final color = hasDebt ? AppTheme.warning : AppTheme.success;
    final paidClasses = _debts.where((d) => d.daDongDu || d.conNo <= 0).length;
    final debtClasses = _debts
        .where((d) => !(d.daDongDu || d.conNo <= 0))
        .length;
    return InfoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: hasDebt
                    ? Icons.account_balance_wallet_outlined
                    : Icons.verified_outlined,
                color: color,
                size: 46,
                iconSize: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDebt ? 'Học phí cần thanh toán' : 'Tình trạng học phí',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      hasDebt ? formatMoney(_totalDebt) : 'Đã hoàn tất học phí',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Làm mới',
                icon: const Icon(Icons.refresh, color: AppTheme.primary),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  'Đã thanh toán',
                  formatMoney(_totalPaid),
                  AppTheme.success,
                ),
              ),
              Expanded(
                child: _summaryItem(
                  'Lớp đã hoàn tất',
                  '$paidClasses/${_debts.length}',
                  AppTheme.primary,
                ),
              ),
              Expanded(
                child: _summaryItem(
                  'Lớp chưa hoàn tất',
                  '$debtClasses lớp',
                  debtClasses > 0 ? AppTheme.warning : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const SoftBanner(
            icon: Icons.info_outline,
            color: AppTheme.textSecondary,
            text:
                'Học phí chỉ được ghi nhận khi trung tâm thu tiền và lập phiếu thu; '
                'trạng thái "hoàn tất học phí" hiển thị khi đã thanh toán đủ. '
                'Khi yêu cầu hủy đăng ký trước khai giảng được trung tâm duyệt, toàn bộ học phí đã đóng sẽ được hoàn lại.',
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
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

  List<Widget> _buildDebts() {
    if (_debts.isEmpty) {
      return const [
        SizedBox(height: 4),
        InfoCard(
          child: EmptyState(
            message: 'Chưa có lớp nào phát sinh học phí.',
            icon: Icons.check_circle_outline,
          ),
        ),
      ];
    }
    return [
      const SectionTitle('Học phí theo lớp'),
      AutoGrid(
        minItemWidth: 330,
        maxColumns: 2,
        children: [for (final item in _debts) _buildDebtCard(item)],
      ),
    ];
  }

  Widget _buildDebtCard(DebtItem item) {
    final paid = item.daDongDu || item.conNo <= 0;
    final partial = !paid && item.daDong > 0;
    final statusColor = paid ? AppTheme.success : AppTheme.warning;
    final statusLabel = paid
        ? 'Đã hoàn tất học phí'
        : partial
        ? 'Đã thanh toán một phần'
        : 'Chưa thanh toán';
    final canOpen = item.lopId > 0;

    return InfoCard(
      onTap: canOpen ? () => _openClass(item.lopId) : null,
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
          const SizedBox(height: 2),
          Text(
            item.tenKhoaHoc,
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
              if (item.trangThaiLop.isNotEmpty)
                StatusChip(
                  label: classStatusLabel(item.trangThaiLop),
                  color: classStatusColor(item.trangThaiLop),
                ),
              if (item.trangThaiGhiDanh.isNotEmpty)
                StatusChip(
                  label: enrollmentStatusLabelVi(item.trangThaiGhiDanh),
                  color: enrollmentStatusColor(item.trangThaiGhiDanh),
                ),
              if (item.biKhoaHocPhi)
                const StatusChip(
                  label: 'Chưa đủ điều kiện học',
                  color: AppTheme.danger,
                )
              else if (item.quaHan && !paid)
                const StatusChip(
                  label: 'Quá hạn thanh toán',
                  color: AppTheme.danger,
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: paid ? 1 : item.paidRatio,
              minHeight: 7,
              backgroundColor: const Color(0xFFE5E7EB),
              color: paid ? AppTheme.success : AppTheme.warning,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            paid
                ? 'Đã hoàn tất học phí'
                : partial
                ? 'Đã thanh toán ${(item.paidRatio * 100).round()}% học phí'
                : 'Chưa thanh toán học phí',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const Divider(height: 20),
          LabelValue(label: 'Học phí', value: formatMoney(item.hocPhi)),
          LabelValue(label: 'Đã thanh toán', value: formatMoney(item.daDong)),
          LabelValue(
            label: 'Còn phải đóng',
            value: paid ? '0 đ' : formatMoney(item.conNo),
          ),
          LabelValue(
            label: 'Hạn thanh toán',
            value: item.hanThanhToan == null || item.hanThanhToan!.isEmpty
                ? '--'
                : formatDate(item.hanThanhToan),
          ),
          if (item.ngayGhiDanh != null && item.ngayGhiDanh!.isNotEmpty)
            LabelValue(
              label: 'Ngày đăng ký',
              value: formatDate(item.ngayGhiDanh),
            ),
          if (paid) ...[
            const SizedBox(height: 8),
            const SoftBanner(
              icon: Icons.verified_outlined,
              color: AppTheme.success,
              text: 'Trung tâm đã ghi nhận thanh toán đầy đủ học phí của lớp này.',
            ),
          ] else ...[
            const SizedBox(height: 8),
            if (item.biKhoaHocPhi)
              const SoftBanner(
                icon: Icons.lock_outline,
                color: AppTheme.danger,
                text:
                    'Lớp đã bắt đầu nhưng học phí chưa hoàn tất — bạn chưa đủ điều kiện học (không được điểm danh, xem tài liệu, nộp bài tập) cho tới khi hoàn tất học phí.',
              )
            else
              SoftBanner(
                icon: Icons.info_outline,
                color: AppTheme.warning,
                text: partial
                    ? 'Đã thanh toán ${formatMoney(item.daDong)}. Còn lại ${formatMoney(item.conNo)} — vui lòng liên hệ văn phòng trung tâm để hoàn tất học phí.'
                    : 'Học phí lớp này chưa được thanh toán. Vui lòng liên hệ văn phòng trung tâm để hoàn tất thủ tục đóng học phí.',
              ),
          ],
          if (canOpen) ...[
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Xem chi tiết lớp',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                Icon(Icons.chevron_right, size: 16, color: AppTheme.primary),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildHistory() {
    if (_payments.isEmpty) {
      return const [
        SizedBox(height: 4),
        InfoCard(
          child: EmptyState(
            message: 'Chưa có giao dịch đóng tiền nào.',
            icon: Icons.receipt_long_outlined,
          ),
        ),
      ];
    }
    return [
      const SectionTitle('Lịch sử đóng tiền'),
      for (final item in _payments)
        InfoCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBadge(
                icon: Icons.receipt_long_outlined,
                color: AppTheme.success,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ClassCodeChip(item.maLop),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatMoney(item.soTien),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.tenKhoaHoc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _historyChip(
                          Icons.schedule_outlined,
                          formatDateTime(item.thoiDiem),
                        ),
                        _historyChip(
                          Icons.payments_outlined,
                          paymentMethodLabel(item.hinhThuc),
                        ),
                        if (item.nguoiThu != null &&
                            item.nguoiThu!.trim().isNotEmpty)
                          _historyChip(
                            Icons.badge_outlined,
                            'Người thu: ${item.nguoiThu!.trim()}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _historyChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE3ECEC)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}
