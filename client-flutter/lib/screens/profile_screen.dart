import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  StudentProfile? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await ApiClient.get('/client/ho-so');
      if (!mounted) return;
      setState(() {
        _profile = StudentProfile.fromJson(raw as Map<String, dynamic>);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await Session.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.user;
    final name = _profile?.hoTen ?? user?.hoTen ?? 'Học viên';
    final initial = name.trim().isEmpty ? 'HV' : name.trim()[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản'),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          InfoCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: const Color(0xFFE3F2FD),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '@${user?.tenDangNhap ?? ''}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                StatusChip(
                  label: user?.roleLabel ?? 'Học viên',
                  color: AppTheme.primary,
                ),
              ],
            ),
          ),
          const SectionTitle('Thông tin cá nhân'),
          InfoCard(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      LabelValue(label: 'Họ tên', value: name),
                      LabelValue(
                        label: 'Ngày sinh',
                        value: formatDate(_profile?.ngaySinh),
                      ),
                      LabelValue(
                        label: 'Điện thoại',
                        value: _profile?.soDienThoai ?? '--',
                      ),
                      LabelValue(
                        label: 'Email',
                        value: _profile?.email ?? user?.email ?? '--',
                      ),
                      LabelValue(
                        label: 'Tài khoản',
                        value: user?.tenDangNhap ?? '--',
                      ),
                    ],
                  ),
          ),
          const SectionTitle('Kết nối'),
          InfoCard(
            child: Column(
              children: [
                LabelValue(label: 'Máy chủ API', value: Session.baseUrl),
                const LabelValue(label: 'Ứng dụng', value: '1.0.0'),
                const LabelValue(
                  label: 'Đồ án',
                  value: 'INT4211 — Đề tài 20',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _logout,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.danger,
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}
