import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'attendance_screen.dart';
import 'class_detail_screen.dart';

/// Kết quả học tập theo từng lớp: điểm tổng kết, các đầu điểm đã công bố và
/// lối tắt sang bảng chuyên cần / chi tiết lớp.
class GradesScreen extends StatefulWidget {
  /// `true` khi nhúng trong HomeShell (không tự bọc Scaffold/AppBar).
  final bool embedded;

  /// Mở chi tiết lớp do HomeShell điều phối; nếu null sẽ tự điều hướng.
  final ValueChanged<int>? onOpenClass;

  const GradesScreen({super.key, this.embedded = false, this.onOpenClass});

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  List<GradeClass> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final raw = await ApiClient.get('/client/diem');
      if (!mounted) return;
      setState(() {
        _items = (raw as List<dynamic>)
            .map((e) => GradeClass.fromJson(e as Map<String, dynamic>))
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
      _handleLoadError('Không tải được điểm. Vui lòng thử lại.');
    }
  }

  void _handleLoadError(String message) {
    if (_items.isEmpty) {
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

  Future<void> _openAttendance() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AttendanceScreen(onOpenClass: widget.onOpenClass),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Điểm số'),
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
    if (_error != null && _items.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    final graded = _items.where((e) => e.diemTongKet != null).toList();
    final average = graded.isEmpty
        ? null
        : graded.fold<double>(0, (sum, e) => sum + e.diemTongKet!) /
              graded.length;
    final publishedCount = _items.fold<int>(
      0,
      (sum, e) => sum + e.bangDiem.where((g) => g.diemSo != null).length,
    );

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
                      icon: Icons.workspace_premium_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kết quả học tập',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Điểm các đầu điểm đã được công bố. '
                            'Điểm tổng kết chỉ được tính khi lớp đã kết thúc và đủ đầu điểm. '
                            'Khi trung tâm công bố điểm mới, bạn sẽ nhận được thông báo trong mục Thông báo.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _summaryStat(
                        'Lớp học',
                        '${_items.length}',
                        AppTheme.primary,
                      ),
                    ),
                    Expanded(
                      child: _summaryStat(
                        'Điểm TB tổng kết',
                        average == null ? '--' : average.toStringAsFixed(2),
                        average == null
                            ? AppTheme.textSecondary
                            : _scoreColor(average),
                      ),
                    ),
                    Expanded(
                      child: _summaryStat(
                        'Đầu điểm',
                        '$publishedCount',
                        AppTheme.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openAttendance,
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('Xem chuyên cần theo lớp'),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Bảng điểm theo lớp'),
          if (_items.isEmpty)
            const InfoCard(
              child: EmptyState(
                message: 'Chưa có điểm nào được công bố.',
                icon: Icons.workspace_premium_outlined,
              ),
            )
          else
            AutoGrid(
              minItemWidth: 330,
              maxColumns: 2,
              children: [for (final item in _items) _buildCard(item)],
            ),
        ],
      ),
    );
  }

  Widget _summaryStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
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

  Color _scoreColor(double? score) {
    if (score == null) return AppTheme.textSecondary;
    if (score >= 8) return AppTheme.success;
    if (score >= 5) return AppTheme.primary;
    return AppTheme.danger;
  }

  Widget _buildCard(GradeClass item) {
    final total = item.diemTongKet;
    final totalColor = _scoreColor(total);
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: totalColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  total == null
                      ? 'Chưa tổng kết'
                      : 'Tổng kết ${total.toStringAsFixed(1)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: totalColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.tenKhoaHoc,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryDark,
            ),
          ),
          if (item.trangThaiLop.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusChip(
                  label: classStatusLabel(item.trangThaiLop),
                  color: classStatusColor(item.trangThaiLop),
                ),
                StatusChip(
                  label: item.tongDauDiem > 0
                      ? 'Đã công bố ${item.bangDiem.length}/${item.tongDauDiem} đầu điểm'
                      : 'Đã công bố ${item.bangDiem.length} đầu điểm',
                  color: AppTheme.success,
                ),
                if (item.trangThaiLop != 'DA_KET_THUC' && total == null)
                  const StatusChip(
                    label: 'Chưa có tổng kết',
                    color: AppTheme.textSecondary,
                  ),
              ],
            ),
          ],
          const Divider(height: 20),
          if (item.bangDiem.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có đầu điểm nào được công bố.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
            )
          else
            ...item.bangDiem.map((grade) {
              final score = grade.diemSo;
              final scoreColor = _scoreColor(score);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        grade.tenDauDiem,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    Text(
                      'Hệ số ${grade.heSo.toStringAsFixed(grade.heSo == grade.heSo.roundToDouble() ? 0 : 1)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 44,
                      child: Text(
                        score == null ? '--' : score.toStringAsFixed(1),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: scoreColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          if (total == null) ...[
            const SizedBox(height: 8),
            SoftBanner(
              icon: Icons.info_outline,
              color: AppTheme.textSecondary,
              text: item.trangThaiLop == 'DA_KET_THUC'
                  ? 'Chưa đủ đầu điểm đã công bố để tính điểm tổng kết.'
                  : 'Điểm tổng kết chỉ được tính khi lớp đã kết thúc và đủ các đầu điểm.',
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
}
