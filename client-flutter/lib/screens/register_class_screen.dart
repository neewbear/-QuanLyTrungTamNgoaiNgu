import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';

class RegisterClassScreen extends StatefulWidget {
  const RegisterClassScreen({super.key});

  @override
  State<RegisterClassScreen> createState() => _RegisterClassScreenState();
}

class _RegisterClassScreenState extends State<RegisterClassScreen> {
  List<OpenClass> _items = [];
  bool _loading = true;
  String? _error;
  int? _registeringId;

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
      final raw = await ApiClient.get('/client/lop-con-cho');
      if (!mounted) return;
      setState(() {
        _items = (raw as List<dynamic>)
            .map((e) => OpenClass.fromJson(e as Map<String, dynamic>))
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
        _error = 'Không tải được danh sách lớp.';
        _loading = false;
      });
    }
  }

  Future<void> _register(OpenClass item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận đăng ký'),
        content: Text(
          'Đăng ký lớp ${item.maLop} — ${item.tenKhoaHoc}?\n'
          'Học phí: ${formatMoney(item.hocPhi)}',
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
    if (confirmed != true) return;

    setState(() => _registeringId = item.lopId);
    try {
      await ApiClient.post('/client/dang-ky', {'lop_id': item.lopId});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã đăng ký lớp ${item.maLop} thành công')),
      );
      // Trả kết quả cho màn tổng quan để tải lại danh sách lớp.
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng ký thất bại. Vui lòng thử lại.')),
      );
    } finally {
      if (mounted) setState(() => _registeringId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng ký lớp'),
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
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    if (_items.isEmpty) {
      return const EmptyState(
        message: 'Hiện không có lớp nào còn chỗ.',
        icon: Icons.event_available_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _items.length,
        itemBuilder: (context, index) => _buildCard(_items[index]),
      ),
    );
  }

  Widget _buildCard(OpenClass item) {
    final busy = _registeringId == item.lopId;
    return InfoCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.maLop,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
              ),
              StatusChip(
                label: 'Còn ${item.conCho} chỗ',
                color: item.conCho <= 3 ? AppTheme.warning : AppTheme.success,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            item.tenKhoaHoc,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const Divider(height: 20),
          LabelValue(
            label: 'Khai giảng',
            value: formatDate(item.khaiGiang),
          ),
          LabelValue(label: 'Bế giảng', value: formatDate(item.beGiang)),
          LabelValue(
            label: 'Giáo viên',
            value: item.tenGiaoVien,
          ),
          LabelValue(label: 'Phòng học', value: item.tenPhong),
          LabelValue(label: 'Học phí', value: formatMoney(item.hocPhi)),
          LabelValue(
            label: 'Sĩ số',
            value: '${item.soHocVien}/${item.siSoToiDa} học viên',
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: busy ? null : () => _register(item),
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
            label: Text(busy ? 'Đang đăng ký...' : 'Đăng ký lớp này'),
          ),
        ],
      ),
    );
  }
}
