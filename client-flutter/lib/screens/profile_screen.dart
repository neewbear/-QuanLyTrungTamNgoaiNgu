import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/sections.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import '../widgets/common.dart';
import 'attendance_screen.dart';
import 'login_screen.dart';

/// Hồ sơ cá nhân: thông tin học viên, chỉnh sửa số điện thoại / ngày sinh /
/// email, lối tắt các chức năng khác và đăng xuất.
class ProfileScreen extends StatefulWidget {
  /// `true` khi nhúng trong HomeShell (không tự bọc Scaffold/AppBar).
  final bool embedded;

  /// Điều hướng sang mục khác do HomeShell cung cấp (chỉ dùng khi embedded).
  final ValueChanged<LmsSection>? onOpenSection;

  const ProfileScreen({super.key, this.embedded = false, this.onOpenSection});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  StudentProfile? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_profile == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final raw = await ApiClient.get('/client/ho-so');
      if (!mounted) return;
      setState(() {
        _profile = StudentProfile.fromJson(raw as Map<String, dynamic>);
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final message = e.unauthorized
          ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
          : e.message;
      _handleLoadError(message);
    } catch (_) {
      if (!mounted) return;
      _handleLoadError('Không tải được hồ sơ cá nhân. Vui lòng thử lại.');
    }
  }

  void _handleLoadError(String message) {
    if (_profile == null) {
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

  Future<void> _openEdit() async {
    final profile = _profile;
    if (profile == null) return;
    final updated = await showModalBottomSheet<StudentProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _EditProfileSheet(profile: profile),
    );
    if (updated == null || !mounted) return;

    setState(() {
      _profile = StudentProfile(
        id: updated.id,
        hoTen: updated.hoTen.isEmpty ? profile.hoTen : updated.hoTen,
        ngaySinh: updated.ngaySinh,
        soDienThoai: updated.soDienThoai,
        tenDangNhap: updated.tenDangNhap.isEmpty
            ? profile.tenDangNhap
            : updated.tenDangNhap,
        email: updated.email,
      );
    });

    final user = Session.user;
    if (user != null && user.email != updated.email) {
      await Session.saveUser(
        AppUser(
          id: user.id,
          tenDangNhap: user.tenDangNhap,
          hoTen: user.hoTen,
          email: updated.email,
          vaiTro: user.vaiTro,
          hocVienId: user.hocVienId,
        ),
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cập nhật hồ sơ thành công')),
    );
    await _load();
  }

  Future<void> _openAttendance() async {
    // Màn chuyên cần là màn đẩy riêng, không nằm trong 10 mục chính.
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AttendanceScreen()),
    );
    if (mounted) await _load();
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
    if (widget.embedded) return _buildBody();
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
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _profile == null) return const LoadingView();
    if (_error != null && _profile == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    final user = Session.user;
    final profile = _profile;
    final name = profile?.hoTen ?? user?.hoTen ?? 'Học viên';
    final initial = name.trim().isEmpty ? 'HV' : name.trim()[0].toUpperCase();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primaryDark, AppTheme.primaryLight],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.accent.withValues(alpha: 0.9),
                      width: 1.6,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '@${profile?.tenDangNhap ?? user?.tenDangNhap ?? ''}',
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusChip(
                            label: user?.roleLabel ?? 'Học viên',
                            color: Colors.white,
                          ),
                          if ((profile?.email ?? user?.email ?? '')
                              .trim()
                              .isNotEmpty)
                            StatusChip(
                              label: profile?.email ?? user?.email ?? '',
                              color: AppTheme.accent,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(
            'Thông tin cá nhân',
            action: TextButton.icon(
              onPressed: _profile == null ? null : _openEdit,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Chỉnh sửa'),
            ),
          ),
          InfoCard(
            child: _loading && profile == null
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      LabelValue(label: 'Họ tên', value: name),
                      LabelValue(
                        label: 'Ngày sinh',
                        value: profile?.ngaySinh == null
                            ? '--'
                            : formatDate(profile?.ngaySinh),
                      ),
                      LabelValue(
                        label: 'Điện thoại',
                        value: (profile?.soDienThoai ?? '').isEmpty
                            ? '--'
                            : profile!.soDienThoai!,
                      ),
                      LabelValue(
                        label: 'Email',
                        value: (profile?.email ?? user?.email ?? '').isEmpty
                            ? '--'
                            : (profile?.email ?? user?.email)!,
                      ),
                      LabelValue(
                        label: 'Tài khoản',
                        value: profile?.tenDangNhap ?? user?.tenDangNhap ?? '--',
                      ),
                    ],
                  ),
          ),
          if (widget.onOpenSection != null) ...[
            const SectionTitle('Chức năng khác'),
            _buildShortcuts(),
          ],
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

  Widget _buildShortcuts() {
    final open = widget.onOpenSection!;
    final tiles = <Widget>[
      FeatureTile(
        icon: Icons.school_outlined,
        title: 'Khóa học',
        subtitle: 'Lớp & đăng ký',
        color: const Color(0xFF0E7490),
        onTap: () => open(LmsSection.courses),
      ),
      FeatureTile(
        icon: Icons.menu_book_outlined,
        title: 'Tài liệu',
        subtitle: 'Giáo trình, bài đọc',
        color: AppTheme.primary,
        onTap: () => open(LmsSection.materials),
      ),
      FeatureTile(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Học phí',
        subtitle: 'Công nợ & lịch sử',
        color: AppTheme.warning,
        onTap: () => open(LmsSection.tuition),
      ),
      FeatureTile(
        icon: Icons.newspaper_outlined,
        title: 'Tin tức',
        subtitle: 'Sự kiện trung tâm',
        color: const Color(0xFF6D28D9),
        onTap: () => open(LmsSection.news),
      ),
      FeatureTile(
        icon: Icons.support_agent_outlined,
        title: 'Hỗ trợ',
        subtitle: 'Gửi yêu cầu, góp ý',
        color: AppTheme.success,
        onTap: () => open(LmsSection.support),
      ),
      FeatureTile(
        icon: Icons.fact_check_outlined,
        title: 'Chuyên cần',
        subtitle: 'Tỷ lệ vắng theo lớp',
        color: const Color(0xFF0891B2),
        onTap: _openAttendance,
      ),
    ];
    return AutoGrid(
      minItemWidth: 150,
      maxColumns: 3,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final tile in tiles) SizedBox(height: 112, child: tile),
      ],
    );
  }
}

/// Bottom sheet chỉnh sửa số điện thoại, ngày sinh và email.
class _EditProfileSheet extends StatefulWidget {
  final StudentProfile profile;

  const _EditProfileSheet({required this.profile});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _dobController;
  String _dob = '';
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: widget.profile.soDienThoai ?? '',
    );
    _emailController = TextEditingController(text: widget.profile.email ?? '');
    final rawDob = dateOnly(widget.profile.ngaySinh);
    _dob = parseDateOnly(rawDob) == null ? '' : rawDob;
    _dobController = TextEditingController(
      text: _dob.isEmpty ? '' : formatDate(_dob),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = parseDateOnly(_dob) ?? DateTime(2000, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1940, 1, 1),
      lastDate: now,
      helpText: 'Chọn ngày sinh',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = formatDateOnly(picked);
      _dobController.text = formatDate(_dob);
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    try {
      final raw = await ApiClient.put('/client/ho-so', {
        'so_dien_thoai': phone,
        'ngay_sinh': _dob,
        'email': email,
      });
      if (!mounted) return;
      final hoSo = raw is Map ? raw['ho_so'] : null;
      final result = hoSo is Map
          ? StudentProfile.fromJson(Map<String, dynamic>.from(hoSo))
          : StudentProfile(
              id: widget.profile.id,
              hoTen: widget.profile.hoTen,
              ngaySinh: _dob.isEmpty ? null : _dob,
              soDienThoai: phone.isEmpty ? null : phone,
              tenDangNhap: widget.profile.tenDangNhap,
              email: email.isEmpty ? null : email,
            );
      Navigator.of(context).pop(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Không lưu được thông tin. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1D5DB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Chỉnh sửa thông tin cá nhân',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          tooltip: 'Đóng',
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const SoftBanner(
                      icon: Icons.info_outline,
                      color: AppTheme.textSecondary,
                      text:
                          'Họ tên và tên đăng nhập do trung tâm quản lý. Bạn có thể cập nhật số điện thoại, ngày sinh và email liên hệ.',
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_submitting,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại',
                        hintText: 'Ví dụ: 0935128467',
                        prefixIcon: Icon(Icons.phone_outlined, size: 19),
                        counterText: '',
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.isEmpty) return null;
                        if (!RegExp(r'^0\d{9}$').hasMatch(text)) {
                          return 'Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dobController,
                      readOnly: true,
                      enabled: !_submitting,
                      onTap: _pickDate,
                      decoration: InputDecoration(
                        labelText: 'Ngày sinh',
                        hintText: 'Chạm để chọn ngày',
                        prefixIcon: const Icon(
                          Icons.cake_outlined,
                          size: 19,
                        ),
                        suffixIcon: _dob.isEmpty
                            ? const Icon(Icons.calendar_today_outlined, size: 18)
                            : IconButton(
                                tooltip: 'Xóa ngày sinh',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: _submitting
                                    ? null
                                    : () => setState(() {
                                          _dob = '';
                                          _dobController.clear();
                                        }),
                              ),
                      ),
                      validator: (_) {
                        if (_dob.isEmpty) return null;
                        if (parseDateOnly(_dob) == null) {
                          return 'Ngày sinh không hợp lệ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      enabled: !_submitting,
                      keyboardType: TextInputType.emailAddress,
                      maxLength: 100,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'ten.ban@saola.edu.vn',
                        prefixIcon: Icon(Icons.email_outlined, size: 19),
                        counterText: '',
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.isEmpty) return null;
                        if (text.length > 100) {
                          return 'Email tối đa 100 ký tự';
                        }
                        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
                          return 'Email không hợp lệ';
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppTheme.danger,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(_submitting ? 'Đang lưu...' : 'Lưu thay đổi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
