import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

class _StatusOption {
  final String key;
  final String label;
  const _StatusOption(this.key, this.label);
}

const List<_StatusOption> _statusOptions = [
  _StatusOption('all', 'Tất cả'),
  _StatusOption('chua_nop', 'Chưa nộp'),
  _StatusOption('da_nop', 'Đã nộp'),
  _StatusOption('da_cham', 'Đã chấm'),
  _StatusOption('qua_han', 'Quá hạn'),
  _StatusOption('dang_mo', 'Đang mở'),
];

/// Danh sách bài tập, bài kiểm tra của học viên với bộ lọc trạng thái & lớp.
class AssignmentsScreen extends StatefulWidget {
  final Future<void> Function(int) onOpenAssignment;

  const AssignmentsScreen({super.key, required this.onOpenAssignment});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  List<Assignment> _all = [];
  List<MyClass> _classes = [];
  bool _loading = true;
  String? _error;
  String _statusKey = 'all';
  int? _classFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _all.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/bai-tap'),
        ApiClient.get('/client/lop-cua-toi?trang_thai=tat_ca'),
      ]);
      if (!mounted) return;
      setState(() {
        _all = (results[0] as List<dynamic>)
            .map((e) => Assignment.fromJson(e as Map<String, dynamic>))
            .toList();
        _classes = (results[1] as List<dynamic>)
            .map((e) => MyClass.fromJson(e as Map<String, dynamic>))
            .toList();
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
        _error = 'Không tải được danh sách bài tập. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  List<Assignment> get _base {
    if (_classFilter == null) return _all;
    return _all.where((a) => a.lopId == _classFilter).toList();
  }

  bool _matchesStatus(Assignment a, String key) {
    switch (key) {
      case 'chua_nop':
        return a.tinhTrang == 'ChuaNop';
      case 'da_nop':
        return a.tinhTrang == 'DaNop';
      case 'da_cham':
        return a.tinhTrang == 'DaCham';
      case 'qua_han':
        return a.tinhTrang == 'QuaHan';
      case 'dang_mo':
        return a.conHan;
      default:
        return true;
    }
  }

  int _countStatus(List<Assignment> source, String key) =>
      source.where((a) => _matchesStatus(a, key)).length;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    final base = _base;
    final filtered = base.where((a) => _matchesStatus(a, _statusKey)).toList();
    final chuaNop = _countStatus(_all, 'chua_nop');
    final quaHan = _countStatus(_all, 'qua_han');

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
                      icon: Icons.assignment_outlined,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bài tập & kiểm tra',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Theo dõi hạn nộp, nộp bài và kết quả chấm điểm.',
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
                if (_classes.any((c) => c.biKhoaHocPhi)) ...[
                  const SizedBox(height: 10),
                  const SoftBanner(
                    icon: Icons.lock_outline,
                    color: AppTheme.danger,
                    text:
                        'Bài tập của lớp đã bắt đầu nhưng chưa hoàn tất học phí đang tạm ẩn. Vui lòng hoàn tất học phí để xem và nộp bài tập.',
                  ),
                ],
                if (chuaNop > 0 || quaHan > 0) ...[
                  const SizedBox(height: 10),
                  if (quaHan > 0)
                    SoftBanner(
                      icon: Icons.warning_amber_rounded,
                      color: AppTheme.danger,
                      text:
                          'Bạn có $quaHan bài tập đã quá hạn chưa nộp'
                          '${chuaNop > 0 ? ' và $chuaNop bài đang chờ nộp' : ''}.',
                    )
                  else
                    SoftBanner(
                      icon: Icons.info_outline,
                      color: AppTheme.warning,
                      text: 'Bạn còn $chuaNop bài tập chưa nộp.',
                    ),
                ],
                const Divider(height: 22),
                Wrap(
                  children: [
                    for (final option in _statusOptions)
                      ChoicePill(
                        label: option.label,
                        selected: _statusKey == option.key,
                        count: _countStatus(base, option.key),
                        onTap: () => setState(() => _statusKey = option.key),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                DropdownButtonFormField<int?>(
                  key: ValueKey('assignment-class-${_classFilter ?? 'all'}'),
                  initialValue: _classFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lọc theo lớp',
                    prefixIcon: Icon(Icons.filter_alt_outlined, size: 19),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tất cả lớp học'),
                    ),
                    for (final item in _classes)
                      DropdownMenuItem<int?>(
                        value: item.lopId,
                        child: Text(
                          '${item.maLop} • ${item.tenKhoaHoc}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _classFilter = value),
                ),
              ],
            ),
          ),
          SectionTitle('Danh sách bài tập (${filtered.length})'),
          if (filtered.isEmpty)
            InfoCard(
              child: EmptyState(
                message: _all.isEmpty
                    ? (_classes.any((c) => c.biKhoaHocPhi)
                          ? 'Bài tập của lớp chưa hoàn tất học phí đang tạm ẩn. Vui lòng hoàn tất học phí để xem và nộp bài tập.'
                          : 'Các lớp của bạn chưa có bài tập nào.')
                    : 'Không có bài tập nào phù hợp với bộ lọc hiện tại.',
                icon: Icons.assignment_turned_in_outlined,
              ),
            )
          else
            AutoGrid(
              minItemWidth: 320,
              maxColumns: 3,
              children: [
                for (final item in filtered)
                  AssignmentCard(
                    item: item,
                    onTap: () async {
                      await widget.onOpenAssignment(item.id);
                      if (mounted) await _load();
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
