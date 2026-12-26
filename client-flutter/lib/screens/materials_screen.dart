import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/link_opener.dart';
import '../widgets/common.dart';
import '../widgets/lms_cards.dart';

/// Kho tài liệu học tập của học viên: tìm kiếm, lọc theo lớp & loại tài liệu,
/// mở tài liệu trong trình duyệt.
class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<LearningMaterial> _all = [];
  List<MyClass> _classes = [];
  bool _loading = true;
  String? _error;
  int? _classFilter;
  String? _typeFilter;
  String _query = '';

  static const List<String> _types = ['PDF', 'BAI_DOC', 'VIDEO', 'BAI_TAP', 'KHAC'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _all.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get('/client/tai-lieu'),
        ApiClient.get('/client/lop-cua-toi?trang_thai=tat_ca'),
      ]);
      if (!mounted) return;
      setState(() {
        _all = (results[0] as List<dynamic>)
            .map((e) => LearningMaterial.fromJson(e as Map<String, dynamic>))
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
        _error = 'Không tải được tài liệu. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  List<LearningMaterial> get _filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((item) {
      if (_classFilter != null && item.lopId != _classFilter) return false;
      if (_typeFilter != null && item.loai != _typeFilter) return false;
      if (q.isNotEmpty) {
        final haystack =
            '${item.tieuDe} ${item.moTa ?? ''} ${item.maLop} ${item.tenKhoaHoc}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  int _countByType(String type) =>
      _all.where((e) => e.loai == type).length;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);

    final filtered = _filtered;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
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
                        'Chạm để xem quy định chung của trung tâm.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Icon(
                  Icons.open_in_new,
                  size: 18,
                  color: AppTheme.primary,
                ),
              ],
            ),
          ),
          if (_classes.any((c) => c.biKhoaHocPhi)) ...[
            const SizedBox(height: 12),
            const SoftBanner(
              icon: Icons.lock_outline,
              color: AppTheme.danger,
              text:
                  'Tài liệu của lớp đã bắt đầu nhưng chưa hoàn tất học phí đang tạm ẩn. Vui lòng hoàn tất học phí để xem tài liệu.',
            ),
          ],
          const SizedBox(height: 12),
          InfoCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Tìm theo tên tài liệu, mô tả, lớp...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Xóa tìm kiếm',
                            icon: const Icon(Icons.close, size: 19),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Lớp học',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoicePill(
                        label: 'Tất cả lớp',
                        selected: _classFilter == null,
                        count: _all.length,
                        onTap: () => setState(() => _classFilter = null),
                      ),
                      for (final item in _classes)
                        ChoicePill(
                          label: item.maLop,
                          icon: Icons.class_outlined,
                          selected: _classFilter == item.lopId,
                          onTap: () =>
                              setState(() => _classFilter = item.lopId),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Loại tài liệu',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  children: [
                    ChoicePill(
                      label: 'Tất cả',
                      selected: _typeFilter == null,
                      onTap: () => setState(() => _typeFilter = null),
                    ),
                    for (final type in _types)
                      ChoicePill(
                        label: materialTypeLabel(type),
                        icon: materialTypeIcon(type),
                        color: materialTypeColor(type),
                        selected: _typeFilter == type,
                        count: _countByType(type),
                        onTap: () => setState(() => _typeFilter = type),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SectionTitle('Tài liệu (${filtered.length})'),
          if (filtered.isEmpty)
            InfoCard(
              child: EmptyState(
                message: _all.isEmpty
                    ? (_classes.any((c) => c.biKhoaHocPhi)
                          ? 'Tài liệu của lớp chưa hoàn tất học phí đang tạm ẩn. Vui lòng hoàn tất học phí để xem tài liệu.'
                          : 'Các lớp của bạn chưa có tài liệu nào được đăng.')
                    : 'Không tìm thấy tài liệu phù hợp với bộ lọc hiện tại.',
                icon: Icons.menu_book_outlined,
                action: _all.isNotEmpty
                    ? OutlinedButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _classFilter = null;
                            _typeFilter = null;
                          });
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                        label: const Text('Xóa bộ lọc'),
                      )
                    : null,
              ),
            )
          else
            AutoGrid(
              minItemWidth: 300,
              maxColumns: 3,
              children: [
                for (final item in filtered)
                  MaterialCard(
                    item: item,
                    onOpen: () => openLearningLink(context, item.duongDan),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
