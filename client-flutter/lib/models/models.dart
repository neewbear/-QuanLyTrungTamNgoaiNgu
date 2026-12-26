import '../core/formatters.dart';

class AppUser {
  final int id;
  final String tenDangNhap;
  final String hoTen;
  final String? email;
  final String vaiTro;
  final int? hocVienId;

  const AppUser({
    required this.id,
    required this.tenDangNhap,
    required this.hoTen,
    this.email,
    required this.vaiTro,
    this.hocVienId,
  });

  bool get isParent => vaiTro == 'PHU_HUYNH';

  String get roleLabel {
    switch (vaiTro) {
      case 'HOC_VIEN':
        return 'Học viên';
      case 'PHU_HUYNH':
        return 'Phụ huynh';
      default:
        return vaiTro;
    }
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: toInt(json['id']),
      tenDangNhap: json['ten_dang_nhap']?.toString() ?? '',
      hoTen: json['ho_ten']?.toString() ?? '',
      email: json['email']?.toString(),
      vaiTro: json['vai_tro']?.toString() ?? '',
      hocVienId: json['hoc_vien_id'] == null
          ? null
          : toInt(json['hoc_vien_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ten_dang_nhap': tenDangNhap,
    'ho_ten': hoTen,
    'email': email,
    'vai_tro': vaiTro,
    'hoc_vien_id': hocVienId,
  };
}

class StudentProfile {
  final int id;
  final String hoTen;
  final String? ngaySinh;
  final String? soDienThoai;
  final String tenDangNhap;
  final String? email;

  const StudentProfile({
    required this.id,
    required this.hoTen,
    this.ngaySinh,
    this.soDienThoai,
    required this.tenDangNhap,
    this.email,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: toInt(json['id']),
      hoTen: json['ho_ten']?.toString() ?? '',
      ngaySinh: json['ngay_sinh']?.toString(),
      soDienThoai: json['so_dien_thoai']?.toString(),
      tenDangNhap: json['ten_dang_nhap']?.toString() ?? '',
      email: json['email']?.toString(),
    );
  }
}

class MyClass {
  final int ghiDanhId;
  final String trangThai;
  final String? ngayGhiDanh;
  final int lopId;
  final String maLop;
  final String trangThaiLop;
  final String? khaiGiang;
  final String? beGiang;
  final String? batDauLop;
  final String? ketThucLop;
  final int khoaHocId;
  final String tenKhoaHoc;
  final String? trinhDo;
  final String? moTa;
  final double hocPhi;
  final int soBuoi;
  final String tenMon;
  final String tenGiaoVien;
  final String tenPhong;
  final int siSoToiDa;
  final int tongBuoi;
  final int daHoc;
  final int coMat;
  final int soPhieuThu;
  final double daDong;
  final double conNo;
  final bool daDongDu;

  /// Lớp đã tới ngày khai giảng nhưng học phí chưa đủ: học viên chưa đủ điều kiện học
  /// (không được điểm danh, nhập điểm, xem tài liệu, nộp bài tập...).
  final bool biKhoaHocPhi;
  final bool duDieuKienHoc;
  final bool coTheHuy;
  final bool daKhaiGiang;
  final bool daKetThuc;

  /// Yêu cầu hủy đăng ký gần nhất của lớp (nếu có).
  final int? yeuCauHuyId;
  final String? yeuCauHuyTrangThai;
  final String? yeuCauHuyLyDo;
  final String? yeuCauHuyPhanHoi;
  final String? yeuCauHuyNgayTao;
  final String? yeuCauHuyNgayXuLy;

  /// Có thể gửi yêu cầu hủy đăng ký mới (lớp chưa khai giảng và chưa có yêu cầu chờ duyệt).
  final bool coTheYeuCauHuy;

  const MyClass({
    required this.ghiDanhId,
    required this.trangThai,
    this.ngayGhiDanh,
    required this.lopId,
    required this.maLop,
    this.trangThaiLop = '',
    this.khaiGiang,
    this.beGiang,
    this.batDauLop,
    this.ketThucLop,
    this.khoaHocId = 0,
    required this.tenKhoaHoc,
    this.trinhDo,
    this.moTa,
    required this.hocPhi,
    required this.soBuoi,
    required this.tenMon,
    required this.tenGiaoVien,
    required this.tenPhong,
    this.siSoToiDa = 0,
    required this.tongBuoi,
    this.daHoc = 0,
    required this.coMat,
    this.soPhieuThu = 0,
    this.daDong = 0,
    this.conNo = 0,
    this.daDongDu = false,
    this.biKhoaHocPhi = false,
    this.duDieuKienHoc = true,
    this.coTheHuy = false,
    this.daKhaiGiang = false,
    this.daKetThuc = false,
    this.yeuCauHuyId,
    this.yeuCauHuyTrangThai,
    this.yeuCauHuyLyDo,
    this.yeuCauHuyPhanHoi,
    this.yeuCauHuyNgayTao,
    this.yeuCauHuyNgayXuLy,
    this.coTheYeuCauHuy = false,
  });

  bool get choDuyetHuy => yeuCauHuyTrangThai == 'ChoDuyet';

  bool get biTuChoiHuy => yeuCauHuyTrangThai == 'TuChoi';

  /// Đã thanh toán đầy đủ học phí (chỉ đúng khi trung tâm đã lập phiếu thu).
  bool get daThanhToanDuHocPhi => daDongDu || conNo <= 0;

  /// Đã thanh toán một phần nhưng còn nợ học phí.
  bool get daThanhToanMotPhan => !daThanhToanDuHocPhi && daDong > 0;

  /// Học phí chưa được ghi nhận thanh toán nào.
  bool get chuaThanhToanHocPhi => daDong <= 0 && !daThanhToanDuHocPhi;

  /// Tiến độ học tập = số buổi đã học xong / tổng số buổi (không tính buổi hủy).
  double get progress =>
      tongBuoi == 0 ? 0 : (daHoc / tongBuoi).clamp(0, 1).toDouble();

  int get progressPercent => (progress * 100).round();

  bool get dangHoc => trangThai == 'DangHoc';

  bool get daHoanThanh =>
      trangThai == 'HoanThanh' || trangThaiLop == 'DA_KET_THUC';

  String get lopDangDienRa => batDauLop ?? khaiGiang ?? '';

  factory MyClass.fromJson(Map<String, dynamic> json) {
    return MyClass(
      ghiDanhId: toInt(json['ghi_danh_id']),
      trangThai: json['trang_thai']?.toString() ?? '',
      ngayGhiDanh: json['ngay_ghi_danh']?.toString(),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      beGiang: json['be_giang']?.toString(),
      batDauLop: json['bat_dau_lop']?.toString(),
      ketThucLop: json['ket_thuc_lop']?.toString(),
      khoaHocId: toInt(json['khoa_hoc_id']),
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      trinhDo: json['trinh_do']?.toString(),
      moTa: json['mo_ta']?.toString(),
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      soBuoi: toInt(json['so_buoi']),
      tenMon: json['ten_mon']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      siSoToiDa: toInt(json['si_so_toi_da']),
      tongBuoi: toInt(json['tong_buoi']),
      daHoc: toInt(json['da_hoc']),
      coMat: toInt(json['co_mat']),
      soPhieuThu: toInt(json['so_phieu_thu']),
      daDong: toDouble(json['da_dong']) ?? 0,
      conNo: toDouble(json['con_no']) ?? 0,
      daDongDu: json['da_dong_du'] == true,
      biKhoaHocPhi: json['bi_khoa_hoc_phi'] == true,
      duDieuKienHoc: json['du_dieu_kien_hoc'] != false,
      coTheHuy: json['co_the_huy'] == true,
      daKhaiGiang: json['da_khai_giang'] == true,
      daKetThuc: json['da_ket_thuc'] == true,
      yeuCauHuyId: json['yeu_cau_huy_id'] == null
          ? null
          : toInt(json['yeu_cau_huy_id']),
      yeuCauHuyTrangThai: json['yeu_cau_huy_trang_thai']?.toString(),
      yeuCauHuyLyDo: json['yeu_cau_huy_ly_do']?.toString(),
      yeuCauHuyPhanHoi: json['yeu_cau_huy_phan_hoi']?.toString(),
      yeuCauHuyNgayTao: json['yeu_cau_huy_ngay_tao']?.toString(),
      yeuCauHuyNgayXuLy: json['yeu_cau_huy_ngay_xu_ly']?.toString(),
      coTheYeuCauHuy: json['co_the_yeu_cau_huy'] == true,
    );
  }
}

class FixedSchedule {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final int thuTrongTuan;
  final String gioBatDau;
  final String gioKetThuc;
  final String tenPhong;
  final String tenGiaoVien;

  const FixedSchedule({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.thuTrongTuan,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.tenPhong,
    required this.tenGiaoVien,
  });

  factory FixedSchedule.fromJson(Map<String, dynamic> json) {
    return FixedSchedule(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      thuTrongTuan: toInt(json['thu_trong_tuan']),
      gioBatDau: json['gio_bat_dau']?.toString() ?? '',
      gioKetThuc: json['gio_ket_thuc']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
    );
  }
}

class SessionItem {
  final int id;
  final String? ngay;
  final int soThuTu;
  final String trangThai;
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final String tenPhong;
  final String tenGiaoVien;
  final String? gioBatDau;
  final String? gioKetThuc;

  const SessionItem({
    required this.id,
    this.ngay,
    required this.soThuTu,
    required this.trangThai,
    this.lopId = 0,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.tenPhong,
    required this.tenGiaoVien,
    this.gioBatDau,
    this.gioKetThuc,
  });

  DateTime? get ngayDate => parseDateOnly(ngay);

  String get timeRange {
    if (gioBatDau == null || gioKetThuc == null) return '';
    return '${timeOnly(gioBatDau)} – ${timeOnly(gioKetThuc)}';
  }

  factory SessionItem.fromJson(Map<String, dynamic> json) {
    return SessionItem(
      id: toInt(json['id']),
      ngay: json['ngay']?.toString(),
      soThuTu: toInt(json['so_thu_tu']),
      trangThai: json['trang_thai']?.toString() ?? '',
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      gioBatDau: json['gio_bat_dau']?.toString(),
      gioKetThuc: json['gio_ket_thuc']?.toString(),
    );
  }
}

class ScheduleData {
  final List<FixedSchedule> lichTuan;
  final List<SessionItem> buoiSapToi;

  const ScheduleData({required this.lichTuan, required this.buoiSapToi});

  factory ScheduleData.fromJson(Map<String, dynamic> json) {
    return ScheduleData(
      lichTuan: (json['lich_tuan'] as List<dynamic>? ?? [])
          .map((e) => FixedSchedule.fromJson(e as Map<String, dynamic>))
          .toList(),
      buoiSapToi: (json['buoi_sap_toi'] as List<dynamic>? ?? [])
          .map((e) => SessionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class GradeItem {
  final String tenDauDiem;
  final double heSo;
  final double? diemSo;

  const GradeItem({required this.tenDauDiem, required this.heSo, this.diemSo});

  factory GradeItem.fromJson(Map<String, dynamic> json) {
    return GradeItem(
      tenDauDiem: json['dau_diem']?.toString() ?? '',
      heSo: toDouble(json['he_so']) ?? 0,
      diemSo: toDouble(json['diem_so']),
    );
  }
}

class GradeClass {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final String trangThaiLop;
  final int tongDauDiem;
  final List<GradeItem> bangDiem;
  final double? diemTongKet;

  const GradeClass({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    this.trangThaiLop = '',
    this.tongDauDiem = 0,
    required this.bangDiem,
    this.diemTongKet,
  });

  factory GradeClass.fromJson(Map<String, dynamic> json) {
    return GradeClass(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      tongDauDiem: toInt(json['tong_dau_diem']),
      bangDiem: (json['bang_diem'] as List<dynamic>? ?? [])
          .map((e) => GradeItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      diemTongKet: toDouble(json['diem_tong_ket']),
    );
  }
}

/// Một buổi học trong chi tiết chuyên cần của học viên.
class AttendanceSession {
  final int id;
  final String ngay;
  final int soThuTu;
  final int thuTrongTuan;
  final String gioBatDau;
  final String gioKetThuc;
  final String trangThaiBuoi;
  final bool daHoc;
  final String? diemDanh;
  final String? ghiChu;

  const AttendanceSession({
    required this.id,
    required this.ngay,
    required this.soThuTu,
    required this.thuTrongTuan,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.trangThaiBuoi,
    required this.daHoc,
    this.diemDanh,
    this.ghiChu,
  });

  bool get laHuy => trangThaiBuoi == 'Huy';

  factory AttendanceSession.fromJson(Map<String, dynamic> json) {
    return AttendanceSession(
      id: toInt(json['id']),
      ngay: json['ngay']?.toString() ?? '',
      soThuTu: toInt(json['so_thu_tu']),
      thuTrongTuan: toInt(json['thu_trong_tuan']),
      gioBatDau: json['gio_bat_dau']?.toString() ?? '',
      gioKetThuc: json['gio_ket_thuc']?.toString() ?? '',
      trangThaiBuoi: json['trang_thai_buoi']?.toString() ?? '',
      daHoc: json['da_hoc'] == true,
      diemDanh: json['diem_danh']?.toString(),
      ghiChu: json['ghi_chu']?.toString(),
    );
  }
}

class AttendanceItem {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final String trangThaiLop;

  /// Số buổi đã có điểm danh (giữ tên cũ để tương thích API).
  final int tongBuoi;
  final int tongBuoiKeHoach;
  final int soBuoiDaHoc;
  final int soBuoiConLai;
  final int coMat;
  final int vangCoPhep;
  final int vangKhongPhep;
  final double tyLeVang;
  final bool canhBao;
  final bool biKhoaHocPhi;
  final List<AttendanceSession> chiTietBuoi;

  const AttendanceItem({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    this.trangThaiLop = '',
    required this.tongBuoi,
    this.tongBuoiKeHoach = 0,
    this.soBuoiDaHoc = 0,
    this.soBuoiConLai = 0,
    required this.coMat,
    required this.vangCoPhep,
    required this.vangKhongPhep,
    required this.tyLeVang,
    required this.canhBao,
    this.biKhoaHocPhi = false,
    this.chiTietBuoi = const [],
  });

  /// Chưa có buổi nào được điểm danh (lớp chưa học hoặc chưa điểm danh).
  bool get chuaCoDiemDanh => tongBuoi == 0;

  /// Lớp chưa bắt đầu học buổi nào.
  bool get chuaBatDau => soBuoiDaHoc == 0 && chuaCoDiemDanh;

  double get rate =>
      tongBuoi == 0 ? 0 : (coMat / tongBuoi).clamp(0, 1).toDouble();

  factory AttendanceItem.fromJson(Map<String, dynamic> json) {
    final chiTiet = (json['chi_tiet_buoi'] as List<dynamic>? ?? [])
        .map((e) => AttendanceSession.fromJson(e as Map<String, dynamic>))
        .toList();
    final tongBuoi = toInt(json['tong_buoi']);
    final tongKeHoach = json['tong_buoi_ke_hoach'] == null
        ? chiTiet.length
        : toInt(json['tong_buoi_ke_hoach']);
    final daHoc = json['so_buoi_da_hoc'] == null
        ? chiTiet.where((x) => x.daHoc).length
        : toInt(json['so_buoi_da_hoc']);
    final conLaiRaw = json['so_buoi_con_lai'] == null
        ? tongKeHoach - daHoc
        : toInt(json['so_buoi_con_lai']);
    return AttendanceItem(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      tongBuoi: tongBuoi,
      tongBuoiKeHoach: tongKeHoach,
      soBuoiDaHoc: daHoc,
      soBuoiConLai: conLaiRaw < 0 ? 0 : conLaiRaw,
      coMat: toInt(json['co_mat']),
      vangCoPhep: toInt(json['vang_co_phep']),
      vangKhongPhep: toInt(json['vang_khong_phep']),
      tyLeVang: toDouble(json['ty_le_vang']) ?? 0,
      canhBao: json['canh_bao'] == true,
      biKhoaHocPhi: json['bi_khoa_hoc_phi'] == true,
      chiTietBuoi: chiTiet,
    );
  }
}

class DebtItem {
  final int ghiDanhId;
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final String trangThaiLop;
  final String trangThaiGhiDanh;
  final String? ngayGhiDanh;
  final double hocPhi;
  final double daDong;
  final double conNo;
  final bool daDongDu;
  final String? hanThanhToan;
  final bool quaHan;
  final bool biKhoaHocPhi;

  const DebtItem({
    required this.ghiDanhId,
    this.lopId = 0,
    required this.maLop,
    required this.tenKhoaHoc,
    this.trangThaiLop = '',
    this.trangThaiGhiDanh = '',
    this.ngayGhiDanh,
    required this.hocPhi,
    required this.daDong,
    required this.conNo,
    this.daDongDu = false,
    this.hanThanhToan,
    required this.quaHan,
    this.biKhoaHocPhi = false,
  });

  double get paidRatio {
    if (hocPhi <= 0) return 0;
    return (daDong / hocPhi).clamp(0, 1).toDouble();
  }

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    return DebtItem(
      ghiDanhId: toInt(json['ghi_danh_id']),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      trangThaiGhiDanh: json['trang_thai_ghi_danh']?.toString() ?? '',
      ngayGhiDanh: json['ngay_ghi_danh']?.toString(),
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      daDong: toDouble(json['da_dong']) ?? 0,
      conNo: toDouble(json['con_no']) ?? 0,
      daDongDu: json['da_dong_du'] == true,
      hanThanhToan: json['han_thanh_toan']?.toString(),
      quaHan: json['qua_han'] == true,
      biKhoaHocPhi: json['bi_khoa_hoc_phi'] == true,
    );
  }
}

class PaymentItem {
  final int id;
  final double soTien;
  final String hinhThuc;
  final String? thoiDiem;
  final String maLop;
  final String tenKhoaHoc;
  final String? khaiGiang;
  final String? nguoiThu;

  const PaymentItem({
    required this.id,
    required this.soTien,
    required this.hinhThuc,
    this.thoiDiem,
    required this.maLop,
    required this.tenKhoaHoc,
    this.khaiGiang,
    this.nguoiThu,
  });

  factory PaymentItem.fromJson(Map<String, dynamic> json) {
    return PaymentItem(
      id: toInt(json['id']),
      soTien: toDouble(json['so_tien']) ?? 0,
      hinhThuc: json['hinh_thuc']?.toString() ?? '',
      thoiDiem: json['thoi_diem']?.toString(),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      nguoiThu: json['nguoi_thu']?.toString(),
    );
  }
}

/// Yêu cầu hủy đăng ký lớp do học viên gửi kèm lý do; trung tâm duyệt mới hủy.
class YeuCauHuyDangKy {
  final int id;
  final int ghiDanhId;
  final int hocVienId;
  final int lopId;
  final String maLop;
  final String trangThaiLop;
  final String? khaiGiang;
  final String tenKhoaHoc;
  final double hocPhi;
  final String lyDo;
  final String trangThai;
  final String? phanHoi;
  final String? ngayTao;
  final String? ngayXuLy;
  final double hoanHocPhi;
  final bool conGhiDanh;
  final double daDong;

  const YeuCauHuyDangKy({
    required this.id,
    required this.ghiDanhId,
    required this.hocVienId,
    required this.lopId,
    required this.maLop,
    this.trangThaiLop = '',
    this.khaiGiang,
    required this.tenKhoaHoc,
    required this.hocPhi,
    required this.lyDo,
    required this.trangThai,
    this.phanHoi,
    this.ngayTao,
    this.ngayXuLy,
    this.hoanHocPhi = 0,
    this.conGhiDanh = false,
    this.daDong = 0,
  });

  bool get choDuyet => trangThai == 'ChoDuyet';

  bool get daDuyet => trangThai == 'DaDuyet';

  bool get biTuChoi => trangThai == 'TuChoi';

  factory YeuCauHuyDangKy.fromJson(Map<String, dynamic> json) {
    return YeuCauHuyDangKy(
      id: toInt(json['id']),
      ghiDanhId: toInt(json['ghi_danh_id']),
      hocVienId: toInt(json['hoc_vien_id']),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      lyDo: json['ly_do']?.toString() ?? '',
      trangThai: json['trang_thai']?.toString() ?? '',
      phanHoi: json['phan_hoi']?.toString(),
      ngayTao: json['ngay_tao']?.toString(),
      ngayXuLy: json['ngay_xu_ly']?.toString(),
      hoanHocPhi: toDouble(json['hoan_hoc_phi']) ?? 0,
      conGhiDanh: json['con_ghi_danh'] == true,
      daDong: toDouble(json['da_dong']) ?? 0,
    );
  }
}

class NoticeItem {
  final int id;
  final String tieuDe;
  final String noiDung;
  final String? dangLuc;
  final int lopId;
  final String maLop;
  final String trangThaiLop;
  final String tenKhoaHoc;
  final bool daDoc;

  const NoticeItem({
    required this.id,
    required this.tieuDe,
    required this.noiDung,
    this.dangLuc,
    this.lopId = 0,
    required this.maLop,
    this.trangThaiLop = '',
    required this.tenKhoaHoc,
    this.daDoc = false,
  });

  NoticeItem copyWith({bool? daDoc}) {
    return NoticeItem(
      id: id,
      tieuDe: tieuDe,
      noiDung: noiDung,
      dangLuc: dangLuc,
      lopId: lopId,
      maLop: maLop,
      trangThaiLop: trangThaiLop,
      tenKhoaHoc: tenKhoaHoc,
      daDoc: daDoc ?? this.daDoc,
    );
  }

  factory NoticeItem.fromJson(Map<String, dynamic> json) {
    return NoticeItem(
      id: toInt(json['id']),
      tieuDe: json['tieu_de']?.toString() ?? '',
      noiDung: json['noi_dung']?.toString() ?? '',
      dangLuc: json['dang_luc']?.toString(),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      daDoc: json['da_doc'] == true,
    );
  }
}

class OpenClassSlot {
  final int thuTrongTuan;
  final String gioBatDau;
  final String gioKetThuc;

  const OpenClassSlot({
    required this.thuTrongTuan,
    required this.gioBatDau,
    required this.gioKetThuc,
  });

  factory OpenClassSlot.fromJson(Map<String, dynamic> json) {
    return OpenClassSlot(
      thuTrongTuan: toInt(json['thu_trong_tuan']),
      gioBatDau: json['gio_bat_dau']?.toString() ?? '',
      gioKetThuc: json['gio_ket_thuc']?.toString() ?? '',
    );
  }
}

class OpenClass {
  final int lopId;
  final String maLop;
  final String trangThai;
  final String? khaiGiang;
  final String? beGiang;
  final String? batDauLop;
  final int siSoToiDa;
  final String tenKhoaHoc;
  final String? trinhDo;
  final String? moTa;
  final double hocPhi;
  final String tenGiaoVien;
  final String tenPhong;
  final int soHocVien;
  final int conCho;
  final int soBuoi;
  final List<OpenClassSlot> lich;
  final String? trungLichVo;

  const OpenClass({
    required this.lopId,
    required this.maLop,
    this.trangThai = '',
    this.khaiGiang,
    this.beGiang,
    this.batDauLop,
    required this.siSoToiDa,
    required this.tenKhoaHoc,
    this.trinhDo,
    this.moTa,
    required this.hocPhi,
    required this.tenGiaoVien,
    required this.tenPhong,
    required this.soHocVien,
    required this.conCho,
    this.soBuoi = 0,
    this.lich = const [],
    this.trungLichVo,
  });

  bool get hetCho => siSoToiDa > 0 && conCho <= 0;

  /// Lớp trùng lịch với một lớp học viên đang học / bảo lưu (mã lớp bị trùng).
  String get trungLichMa => (trungLichVo ?? '').trim();

  bool get trungLich => trungLichMa.isNotEmpty;

  factory OpenClass.fromJson(Map<String, dynamic> json) {
    return OpenClass(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThai: json['trang_thai']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      beGiang: json['be_giang']?.toString(),
      batDauLop: json['bat_dau_lop']?.toString(),
      siSoToiDa: toInt(json['si_so_toi_da']),
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      trinhDo: json['trinh_do']?.toString(),
      moTa: json['mo_ta']?.toString(),
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      soHocVien: toInt(json['so_hoc_vien']),
      conCho: toInt(json['con_cho']),
      soBuoi: toInt(json['so_buoi']),
      lich: (json['lich'] as List<dynamic>? ?? [])
          .map((e) => OpenClassSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
      trungLichVo: json['trung_lich_voi']?.toString(),
    );
  }
}

// =====================================================================
// MÔ HÌNH CHO CÁC API LMS MỞ RỘNG
// =====================================================================

class DashboardStats {
  final int soLopDangHoc;
  final int tongLuotDiemDanh;
  final int luotCoMat;
  final int vangCoPhep;
  final int vangKhongPhep;
  final double tyLeChuyenCan;
  final double? diemTrungBinh;
  final int baiTapMo;
  final int baiTapChuaNop;
  final int baiTapDaCham;
  final double? diemBaiTapTb;
  final double hocPhiConNo;
  final int soLopChoHocPhi;
  final int soThongBao;
  final int soThongBaoChuaDoc;
  final int soTinTuc;

  const DashboardStats({
    required this.soLopDangHoc,
    required this.tongLuotDiemDanh,
    required this.luotCoMat,
    required this.vangCoPhep,
    required this.vangKhongPhep,
    required this.tyLeChuyenCan,
    this.diemTrungBinh,
    required this.baiTapMo,
    required this.baiTapChuaNop,
    required this.baiTapDaCham,
    this.diemBaiTapTb,
    required this.hocPhiConNo,
    this.soLopChoHocPhi = 0,
    required this.soThongBao,
    this.soThongBaoChuaDoc = 0,
    required this.soTinTuc,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      soLopDangHoc: toInt(json['so_lop_dang_hoc']),
      tongLuotDiemDanh: toInt(json['tong_luot_diem_danh']),
      luotCoMat: toInt(json['luot_co_mat']),
      vangCoPhep: toInt(json['vang_co_phep']),
      vangKhongPhep: toInt(json['vang_khong_phep']),
      tyLeChuyenCan: toDouble(json['ty_le_chuyen_can']) ?? 0,
      diemTrungBinh: toDouble(json['diem_trung_binh']),
      baiTapMo: toInt(json['bai_tap_mo']),
      baiTapChuaNop: toInt(json['bai_tap_chua_nop']),
      baiTapDaCham: toInt(json['bai_tap_da_cham']),
      diemBaiTapTb: toDouble(json['diem_bai_tap_tb']),
      hocPhiConNo: toDouble(json['hoc_phi_con_no']) ?? 0,
      soLopChoHocPhi: toInt(json['so_lop_cho_hoc_phi']),
      soThongBao: toInt(json['so_thong_bao']),
      soThongBaoChuaDoc: toInt(json['so_thong_bao_chua_doc']),
      soTinTuc: toInt(json['so_tin_tuc']),
    );
  }
}

class DashboardData {
  final StudentProfile? hocVien;
  final DashboardStats thongKe;
  final List<MyClass> lopDangHoc;
  final List<SessionItem> buoiSapToi;
  final List<Assignment> baiTapSapHetHan;
  final List<NoticeItem> thongBaoGanNhat;
  final List<NewsItem> tinTucGanNhat;

  const DashboardData({
    this.hocVien,
    required this.thongKe,
    required this.lopDangHoc,
    required this.buoiSapToi,
    required this.baiTapSapHetHan,
    required this.thongBaoGanNhat,
    required this.tinTucGanNhat,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      return (raw as List<dynamic>? ?? [])
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return DashboardData(
      hocVien: json['hoc_vien'] == null
          ? null
          : StudentProfile.fromJson(json['hoc_vien'] as Map<String, dynamic>),
      thongKe: DashboardStats.fromJson(
        json['thong_ke'] as Map<String, dynamic>? ?? const {},
      ),
      lopDangHoc: parseList(json['lop_dang_hoc'], MyClass.fromJson),
      buoiSapToi: parseList(json['buoi_sap_toi'], SessionItem.fromJson),
      baiTapSapHetHan: parseList(
        json['bai_tap_sap_het_han'],
        Assignment.fromJson,
      ),
      thongBaoGanNhat: parseList(
        json['thong_bao_gan_nhat'],
        NoticeItem.fromJson,
      ),
      tinTucGanNhat: parseList(json['tin_tuc_gan_nhat'], NewsItem.fromJson),
    );
  }
}

/// Một buổi học trong lịch phân theo ngày (`GET /client/lich-hoc`).
class ScheduleEntry {
  final int id;
  final String ngay;
  final int thuTrongTuan;
  final int soThuTu;
  final String trangThai;
  final String? ghiChu;
  final int lopId;
  final String maLop;
  final String trangThaiLop;
  final String tenKhoaHoc;
  final String tenPhong;
  final String tenGiaoVien;
  final String gioBatDau;
  final String gioKetThuc;
  final String batDau;
  final String ketThuc;
  final bool laHuy;
  final bool daHoc;
  final bool dangDienRa;
  final bool sapDienRa;
  final String? diemDanh;
  final String? ghiChuDiemDanh;

  const ScheduleEntry({
    required this.id,
    required this.ngay,
    required this.thuTrongTuan,
    required this.soThuTu,
    required this.trangThai,
    this.ghiChu,
    required this.lopId,
    required this.maLop,
    required this.trangThaiLop,
    required this.tenKhoaHoc,
    required this.tenPhong,
    required this.tenGiaoVien,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.batDau,
    required this.ketThuc,
    required this.laHuy,
    required this.daHoc,
    required this.dangDienRa,
    required this.sapDienRa,
    this.diemDanh,
    this.ghiChuDiemDanh,
  });

  String get dateKey => dateOnly(ngay);
  DateTime? get date => parseDateOnly(ngay);
  String get startHm => timeOnly(gioBatDau);
  String get endHm => timeOnly(gioKetThuc);

  /// Trạng thái hiệu lực để hiển thị trên lịch.
  String get stateKey {
    if (laHuy) return 'huy';
    if (daHoc) return 'da_hoc';
    if (dangDienRa) return 'dang_dien_ra';
    return 'sap_dien_ra';
  }

  factory ScheduleEntry.fromJson(Map<String, dynamic> json) {
    return ScheduleEntry(
      id: toInt(json['id']),
      ngay: json['ngay']?.toString() ?? '',
      thuTrongTuan: toInt(json['thu_trong_tuan']),
      soThuTu: toInt(json['so_thu_tu']),
      trangThai: json['trang_thai']?.toString() ?? '',
      ghiChu: json['ghi_chu']?.toString(),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      gioBatDau: json['gio_bat_dau']?.toString() ?? '',
      gioKetThuc: json['gio_ket_thuc']?.toString() ?? '',
      batDau: json['bat_dau']?.toString() ?? '',
      ketThuc: json['ket_thuc']?.toString() ?? '',
      laHuy: json['la_huy'] == true,
      daHoc: json['da_hoc'] == true,
      dangDienRa: json['dang_dien_ra'] == true,
      sapDienRa: json['sap_dien_ra'] == true,
      diemDanh: json['diem_danh']?.toString(),
      ghiChuDiemDanh: json['ghi_chu_diem_danh']?.toString(),
    );
  }
}

class ScheduleCalendar {
  final String homNay;
  final String bayGio;
  final String tuNgay;
  final String denNgay;
  final List<ScheduleEntry> buoi;

  const ScheduleCalendar({
    required this.homNay,
    required this.bayGio,
    required this.tuNgay,
    required this.denNgay,
    required this.buoi,
  });

  factory ScheduleCalendar.fromJson(Map<String, dynamic> json) {
    return ScheduleCalendar(
      homNay: json['hom_nay']?.toString() ?? '',
      bayGio: json['bay_gio']?.toString() ?? '',
      tuNgay: json['tu_ngay']?.toString() ?? '',
      denNgay: json['den_ngay']?.toString() ?? '',
      buoi: (json['buoi'] as List<dynamic>? ?? [])
          .map((e) => ScheduleEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CourseOffering {
  final int id;
  final String ten;
  final String tenMon;
  final String? trinhDo;
  final String? moTa;
  final int soBuoi;
  final double hocPhi;
  final int soLopMo;
  final int soLop;
  final String? khaiGiangGanNhat;

  const CourseOffering({
    required this.id,
    required this.ten,
    required this.tenMon,
    this.trinhDo,
    this.moTa,
    required this.soBuoi,
    required this.hocPhi,
    required this.soLopMo,
    required this.soLop,
    this.khaiGiangGanNhat,
  });

  factory CourseOffering.fromJson(Map<String, dynamic> json) {
    return CourseOffering(
      id: toInt(json['id']),
      ten: json['ten']?.toString() ?? '',
      tenMon: json['ten_mon']?.toString() ?? '',
      trinhDo: json['trinh_do']?.toString(),
      moTa: json['mo_ta']?.toString(),
      soBuoi: toInt(json['so_buoi']),
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      soLopMo: toInt(json['so_lop_mo']),
      soLop: toInt(json['so_lop']),
      khaiGiangGanNhat: json['khai_giang_gan_nhat']?.toString(),
    );
  }
}

class LearningMaterial {
  final int id;
  final int lopId;
  final String maLop;
  final String trangThaiLop;
  final String tenKhoaHoc;
  final String tieuDe;
  final String? moTa;
  final String loai;
  final String? dungLuong;
  final String? duongDan;
  final String? ngayDang;
  final String? tenGiaoVien;

  const LearningMaterial({
    required this.id,
    required this.lopId,
    required this.maLop,
    this.trangThaiLop = '',
    required this.tenKhoaHoc,
    required this.tieuDe,
    this.moTa,
    required this.loai,
    this.dungLuong,
    this.duongDan,
    this.ngayDang,
    this.tenGiaoVien,
  });

  factory LearningMaterial.fromJson(Map<String, dynamic> json) {
    return LearningMaterial(
      id: toInt(json['id']),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      trangThaiLop: json['trang_thai_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tieuDe: json['tieu_de']?.toString() ?? '',
      moTa: json['mo_ta']?.toString(),
      loai: json['loai']?.toString() ?? 'KHAC',
      dungLuong: json['dung_luong']?.toString(),
      duongDan: json['duong_dan']?.toString(),
      ngayDang: json['ngay_dang']?.toString(),
      tenGiaoVien: json['ten_giao_vien']?.toString(),
    );
  }
}

class Assignment {
  final int id;
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final String tieuDe;
  final String? moTa;
  final String loai;
  final String? hanNop;
  final double diemToiDa;
  final String trangThai;
  final String? ngayTao;
  final int? baiLamId;
  final String? noiDung;
  final double? diem;
  final String? nhanXet;
  final String? baiLamTrangThai;
  final String? ngayNop;
  final bool conHan;
  final bool quaHan;
  final String tinhTrang;
  final bool coTheNop;

  const Assignment({
    required this.id,
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.tieuDe,
    this.moTa,
    required this.loai,
    this.hanNop,
    required this.diemToiDa,
    required this.trangThai,
    this.ngayTao,
    this.baiLamId,
    this.noiDung,
    this.diem,
    this.nhanXet,
    this.baiLamTrangThai,
    this.ngayNop,
    required this.conHan,
    required this.quaHan,
    required this.tinhTrang,
    required this.coTheNop,
  });

  bool get daNop => baiLamId != null;
  bool get daCham => tinhTrang == 'DaCham';
  int get soLanNop => baiLamId == null ? 0 : 1;

  factory Assignment.fromJson(Map<String, dynamic> json) {
    return Assignment(
      id: toInt(json['id']),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tieuDe: json['tieu_de']?.toString() ?? '',
      moTa: json['mo_ta']?.toString(),
      loai: json['loai']?.toString() ?? 'BAI_TAP',
      hanNop: json['han_nop']?.toString(),
      diemToiDa: toDouble(json['diem_toi_da']) ?? 10,
      trangThai: json['trang_thai']?.toString() ?? '',
      ngayTao: json['ngay_tao']?.toString(),
      baiLamId: json['bai_lam_id'] == null ? null : toInt(json['bai_lam_id']),
      noiDung: json['noi_dung']?.toString(),
      diem: toDouble(json['diem']),
      nhanXet: json['nhan_xet']?.toString(),
      baiLamTrangThai: json['bai_lam_trang_thai']?.toString(),
      ngayNop: json['ngay_nop']?.toString(),
      conHan: json['con_han'] == true,
      quaHan: json['qua_han'] == true,
      tinhTrang: json['tinh_trang']?.toString() ?? '',
      coTheNop: json['co_the_nop'] == true,
    );
  }
}

class NewsItem {
  final int id;
  final String tieuDe;
  final String? tomTat;
  final String? noiDung;
  final String danhMuc;
  final String? ngayDang;
  final bool ghim;

  const NewsItem({
    required this.id,
    required this.tieuDe,
    this.tomTat,
    this.noiDung,
    required this.danhMuc,
    this.ngayDang,
    required this.ghim,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: toInt(json['id']),
      tieuDe: json['tieu_de']?.toString() ?? '',
      tomTat: json['tom_tat']?.toString(),
      noiDung: json['noi_dung']?.toString(),
      danhMuc: json['danh_muc']?.toString() ?? 'Khác',
      ngayDang: json['ngay_dang']?.toString(),
      ghim: json['ghim'] == true,
    );
  }
}

class SupportRequest {
  final int id;
  final String tieuDe;
  final String loai;
  final String noiDung;
  final String trangThai;
  final String? phanHoi;
  final String? ngayTao;
  final String? ngayCapNhat;

  const SupportRequest({
    required this.id,
    required this.tieuDe,
    required this.loai,
    required this.noiDung,
    required this.trangThai,
    this.phanHoi,
    this.ngayTao,
    this.ngayCapNhat,
  });

  factory SupportRequest.fromJson(Map<String, dynamic> json) {
    return SupportRequest(
      id: toInt(json['id']),
      tieuDe: json['tieu_de']?.toString() ?? '',
      loai: json['loai']?.toString() ?? 'HO_TRO',
      noiDung: json['noi_dung']?.toString() ?? '',
      trangThai: json['trang_thai']?.toString() ?? 'Moi',
      phanHoi: json['phan_hoi']?.toString(),
      ngayTao: json['ngay_tao']?.toString(),
      ngayCapNhat: json['ngay_cap_nhat']?.toString(),
    );
  }
}

/// Chuyên cần của một lớp trong chi tiết lớp (`/client/lop/:id`).
class ClassAttendance {
  final int tongLuot;
  final int coMat;
  final int diMuon;
  final int vangCoPhep;
  final int vangKhongPhep;
  final double tyLeChuyenCan;
  final int tongBuoi;
  final int daHoc;
  final int soBuoiHuy;
  final List<AttendanceSession> chiTietBuoi;

  const ClassAttendance({
    required this.tongLuot,
    required this.coMat,
    required this.diMuon,
    required this.vangCoPhep,
    required this.vangKhongPhep,
    required this.tyLeChuyenCan,
    required this.tongBuoi,
    required this.daHoc,
    required this.soBuoiHuy,
    this.chiTietBuoi = const [],
  });

  factory ClassAttendance.fromJson(Map<String, dynamic> json) {
    return ClassAttendance(
      tongLuot: toInt(json['tong_luot']),
      coMat: toInt(json['co_mat']),
      diMuon: toInt(json['di_muon']),
      vangCoPhep: toInt(json['vang_co_phep']),
      vangKhongPhep: toInt(json['vang_khong_phep']),
      tyLeChuyenCan: toDouble(json['ty_le_chuyen_can']) ?? 0,
      tongBuoi: toInt(json['tong_buoi']),
      daHoc: toInt(json['da_hoc']),
      soBuoiHuy: toInt(json['so_buoi_huy']),
      chiTietBuoi: (json['chi_tiet_buoi'] as List<dynamic>? ?? [])
          .map((e) => AttendanceSession.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ClassDetail {
  final MyClass lop;
  final List<FixedSchedule> lichHoc;
  final List<LearningMaterial> taiLieu;
  final List<Assignment> baiTap;
  final GradeClass diem;
  final ClassAttendance chuyenCan;

  const ClassDetail({
    required this.lop,
    required this.lichHoc,
    required this.taiLieu,
    required this.baiTap,
    required this.diem,
    required this.chuyenCan,
  });

  factory ClassDetail.fromJson(Map<String, dynamic> json) {
    final lopRaw = Map<String, dynamic>.from(json['lop'] as Map);
    // `/client/lop/:id` trả `trang_thai` là trạng thái lớp và `trang_thai_ghi_danh` là trạng thái ghi danh.
    final lop = MyClass.fromJson({
      ...lopRaw,
      'trang_thai_lop': lopRaw['trang_thai'],
      'trang_thai': lopRaw['trang_thai_ghi_danh'] ?? 'DangHoc',
    });
    final diemRaw = Map<String, dynamic>.from(
      (json['diem'] as Map?) ?? const {},
    );
    // `/client/lop/:id` chỉ trả thứ + giờ cho lịch cố định; bổ sung thông tin lớp
    // để dùng chung thẻ lịch với các màn khác.
    final lichHoc = (json['lich_hoc'] as List<dynamic>? ?? []).map((e) {
      final row = Map<String, dynamic>.from(e as Map);
      row['lop_id'] ??= lopRaw['lop_id'];
      row['ma_lop'] ??= lopRaw['ma_lop'];
      row['ten_khoa_hoc'] ??= lopRaw['ten_khoa_hoc'];
      row['ten_phong'] ??= lopRaw['ten_phong'];
      row['ten_giao_vien'] ??= lopRaw['ten_giao_vien'];
      return FixedSchedule.fromJson(row);
    }).toList();
    return ClassDetail(
      lop: lop,
      lichHoc: lichHoc,
      taiLieu: (json['tai_lieu'] as List<dynamic>? ?? [])
          .map((e) => LearningMaterial.fromJson(e as Map<String, dynamic>))
          .toList(),
      baiTap: (json['bai_tap'] as List<dynamic>? ?? [])
          .map((e) => Assignment.fromJson(e as Map<String, dynamic>))
          .toList(),
      diem: GradeClass.fromJson({
        'lop_id': lopRaw['lop_id'],
        'ma_lop': lopRaw['ma_lop'],
        'ten_khoa_hoc': lopRaw['ten_khoa_hoc'],
        'trang_thai_lop': lopRaw['trang_thai'],
        'bang_diem': diemRaw['bang_diem'] ?? const [],
        'diem_tong_ket': diemRaw['diem_tong_ket'],
      }),
      chuyenCan: ClassAttendance.fromJson(
        (json['chuyen_can'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
    );
  }
}
