import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';

class TuitionScreen extends StatefulWidget {
  const TuitionScreen({super.key});

  @override
  State<TuitionScreen> createState() => _TuitionScreenState();
}

class _TuitionScreenState extends State<TuitionScreen> {
  List<DebtItem> _debts = [];
  List<PaymentItem> _payments = [];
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
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được dữ liệu học phí.';
        _loading = false;
      });
    }
  }

  double get _totalDebt =>
      _debts.fold<double>(0, (sum, item) => sum + item.conNo);

  double get _totalPaid =>
      _payments.fold<double>(0, (sum, item) => sum + item.soTien);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Học phí'),
          actions: [
            IconButton(
              onPressed: _load,
              tooltip: 'Làm mới',
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Color(0xCCFFFFFF),
            tabs: [
              Tab(text: 'Công nợ'),
              Tab(text: 'Lịch sử đóng tiền'),
            ],
          ),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    return TabBarView(
      children: [
        _buildDebtTab(),
        _buildHistoryTab(),
      ],
    );
  }

  Widget _buildDebtTab() {
    if (_debts.isEmpty) {
      return const EmptyState(
        message: 'Không có khoản công nợ nào.',
        icon: Icons.check_circle_outline,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _debts.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return InfoCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: (_totalDebt > 0
                              ? AppTheme.warning
                              : AppTheme.success)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color:
                          _totalDebt > 0 ? AppTheme.warning : AppTheme.success,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tổng còn nợ',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          formatMoney(_totalDebt),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _totalDebt > 0
                                ? AppTheme.warning
                                : AppTheme.success,
                          ),
                        ),
                        Text(
                          'Đã đóng ${formatMoney(_totalPaid)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final item = _debts[index - 1];
          return InfoCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.maLop,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    if (item.quaHan)
                      const StatusChip(
                        label: 'Quá hạn',
                        color: AppTheme.danger,
                      )
                    else if (item.conNo <= 0)
                      const StatusChip(
                        label: 'Đã đủ',
                        color: AppTheme.success,
                      )
                    else
                      const StatusChip(
                        label: 'Chưa đủ',
                        color: AppTheme.warning,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.tenKhoaHoc,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Divider(height: 20),
                LabelValue(label: 'Học phí', value: formatMoney(item.hocPhi)),
                LabelValue(label: 'Đã đóng', value: formatMoney(item.daDong)),
                LabelValue(label: 'Còn nợ', value: formatMoney(item.conNo)),
                LabelValue(
                  label: 'Hạn thanh toán',
                  value: formatDate(item.hanThanhToan),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_payments.isEmpty) {
      return const EmptyState(
        message: 'Chưa có giao dịch đóng tiền nào.',
        icon: Icons.receipt_long_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _payments.length,
        itemBuilder: (context, index) {
          final item = _payments[index];
          return InfoCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppTheme.success,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatMoney(item.soTien),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      Text(
                        '${item.maLop} • ${paymentMethodLabel(item.hinhThuc)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        formatDateTime(item.thoiDiem),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
