import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/class_code.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';
import 'class_detail_screen.dart';

/// Chuyên cần theo từng lớp: tỷ lệ có mặt, số buổi vắng và cảnh báo vắng quá 20%.
class AttendanceScreen extends StatefulWidget {
  /// Mở chi tiết lớp do HomeShell điều phối; nếu null sẽ tự điều hướng.
  final ValueChanged<int>? onOpenClass;

  const AttendanceScreen({super.key, this.onOpenClass});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<AttendanceItem> _items = [];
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
      final raw = await ApiClient.get('/client/chuyen-can');
      if (!mounted) return;
      setState(() {
        _items = (raw as List<dynamic>)
            .map((e) => AttendanceItem.fromJson(e as Map<String, dynamic>))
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
      _handleLoadError('Không tải được dữ liệu chuyên cần. Vui lòng thử lại.');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyên cần'),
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

    final attendedItems = _items.where((e) => e.tongBuoi > 0).toList();
    final totalSessions = attendedItems.fold<int>(0, (s, e) => s + e.tongBuoi);
    final totalAttended = attendedItems.fold<int>(0, (s, e) => s + e.coMat);
    final int? overall = totalSessions == 0
        ? null
        : (totalAttended * 100 / totalSessions).round();
    final warningCount = _items.where((e) => e.canhBao).length;
    final noAttendanceCount = _items.where((e) => e.chuaCoDiemDanh).length;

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
                      icon: Icons.fact_check_outlined,
                      color: AppTheme.success,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chuyên cần theo lớp',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Theo dõi số buổi có mặt, vắng có phép và không phép.',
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
                        'Tỷ lệ có mặt',
                        overall == null ? '--' : '$overall%',
                        overall == null
                            ? AppTheme.textSecondary
                            : _rateColor(overall.toDouble()),
                      ),
                    ),
                    Expanded(
                      child: _summaryStat(
                        'Buổi có mặt',
                        totalSessions == 0
                            ? '--'
                            : '$totalAttended/$totalSessions',
                        totalSessions == 0
                            ? AppTheme.textSecondary
                            : AppTheme.primary,
                      ),
                    ),
                    Expanded(
                      child: _summaryStat(
                        'Lớp cảnh báo',
                        '$warningCount',
                        warningCount > 0
                            ? AppTheme.danger
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (noAttendanceCount > 0) ...[
                  const SizedBox(height: 10),
                  SoftBanner(
                    icon: Icons.info_outline,
                    color: AppTheme.textSecondary,
                    text: noAttendanceCount == _items.length
                        ? 'Các lớp chưa có buổi học nào được điểm danh. Tỷ lệ chuyên cần sẽ hiển thị sau buổi học đầu tiên.'
                        : '$noAttendanceCount lớp chưa có buổi học được điểm danh — chưa tính vào tỷ lệ chung.',
                  ),
                ],
              ],
            ),
          ),
          const SectionTitle('Danh sách lớp'),
          if (_items.isEmpty)
            const InfoCard(
              child: EmptyState(
                message: 'Chưa có dữ liệu điểm danh.',
                icon: Icons.fact_check_outlined,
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

  Color _rateColor(double percent) {
    if (percent >= 90) return AppTheme.success;
    if (percent >= 80) return AppTheme.warning;
    return AppTheme.danger;
  }

  Widget _summaryStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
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

  Widget _buildCard(AttendanceItem item) {
    final percent = (item.rate * 100).round();
    final hasAttendance = !item.chuaCoDiemDanh;
    final color = hasAttendance
        ? _rateColor(percent.toDouble())
        : AppTheme.textSecondary;
    final canOpen = item.lopId > 0;
    final keHoach = item.tongBuoiKeHoach > 0
        ? item.tongBuoiKeHoach
        : item.chiTietBuoi.where((s) => !s.laHuy).length;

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
              if (hasAttendance)
                StatusChip(label: '$percent%', color: color)
              else
                const StatusChip(
                  label: 'Chưa có buổi học',
                  color: AppTheme.textSecondary,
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
            StatusChip(
              label: classStatusLabel(item.trangThaiLop),
              color: classStatusColor(item.trangThaiLop),
            ),
          ],
          if (item.biKhoaHocPhi) ...[
            const SizedBox(height: 8),
            const SoftBanner(
              icon: Icons.lock_outline,
              color: AppTheme.danger,
              text:
                  'Lớp đã bắt đầu nhưng học phí chưa hoàn tất — bạn chưa đủ điều kiện học nên chưa có điểm danh.',
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE3ECEC)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _miniInfo('Kế hoạch', keHoach > 0 ? '$keHoach buổi' : '--'),
                _miniInfo('Đã học', '${item.soBuoiDaHoc} buổi'),
                _miniInfo('Còn lại', '${item.soBuoiConLai} buổi'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (hasAttendance) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: item.rate,
                minHeight: 8,
                backgroundColor: const Color(0xFFE5E7EB),
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Có mặt ${item.coMat}/${item.tongBuoi} buổi đã điểm danh • Vắng ${item.tyLeVang.toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _stat('Có mặt', item.coMat, AppTheme.success)),
                Expanded(
                  child: _stat('Vắng phép', item.vangCoPhep, AppTheme.warning),
                ),
                Expanded(
                  child: _stat(
                    'Không phép',
                    item.vangKhongPhep,
                    AppTheme.danger,
                  ),
                ),
              ],
            ),
          ] else
            SoftBanner(
              icon: Icons.event_busy_outlined,
              color: AppTheme.textSecondary,
              text: item.chuaBatDau
                  ? 'Lớp chưa bắt đầu học. Chuyên cần sẽ được cập nhật sau buổi học đầu tiên.'
                  : 'Chưa có buổi học nào được điểm danh cho lớp này.',
            ),
          if (item.canhBao) ...[
            const SizedBox(height: 10),
            const SoftBanner(
              icon: Icons.warning_amber_rounded,
              color: AppTheme.danger,
              text: 'Cảnh báo: tỷ lệ vắng vượt 20% — có thể ảnh hưởng kết quả học tập.',
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton.icon(
                onPressed: item.chiTietBuoi.isEmpty
                    ? null
                    : () => showAttendanceSessionsSheet(
                        context,
                        maLop: item.maLop,
                        tenKhoaHoc: item.tenKhoaHoc,
                        sessions: item.chiTietBuoi,
                      ),
                icon: const Icon(Icons.event_note_outlined, size: 17),
                label: Text('Chi tiết ${item.chiTietBuoi.length} buổi'),
              ),
              const Spacer(),
              if (canOpen)
                InkWell(
                  onTap: () => _openClass(item.lopId),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Xem lớp',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppTheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniInfo(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryDark,
          ),
        ),
      ],
    );
  }

  Widget _stat(String label, int value, Color color) {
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
        const SizedBox(height: 1),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}
