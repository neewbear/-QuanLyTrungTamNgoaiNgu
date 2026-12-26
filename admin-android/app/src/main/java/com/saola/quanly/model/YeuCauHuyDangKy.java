package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

/** Yêu cầu hủy đăng ký lớp của học viên (học viên gửi kèm lý do, ADMIN duyệt/từ chối). */
public class YeuCauHuyDangKy {
    @SerializedName("id")
    public int id;
    @SerializedName("ghi_danh_id")
    public int ghiDanhId;
    @SerializedName("hoc_vien_id")
    public int hocVienId;
    @SerializedName("ho_ten")
    public String hoTen;
    @SerializedName("lop_id")
    public int lopId;
    @SerializedName("ma_lop")
    public String maLop;
    @SerializedName("ten_khoa_hoc")
    public String tenKhoaHoc;
    @SerializedName("hoc_phi")
    public String hocPhi;
    @SerializedName("khai_giang")
    public String khaiGiang;
    @SerializedName("be_giang")
    public String beGiang;
    @SerializedName("trang_thai_lop")
    public String trangThaiLop;
    @SerializedName("ly_do")
    public String lyDo;
    @SerializedName("trang_thai")
    public String trangThai;
    @SerializedName("phan_hoi")
    public String phanHoi;
    @SerializedName("ngay_tao")
    public String ngayTao;
    @SerializedName("ngay_xu_ly")
    public String ngayXuLy;
    @SerializedName("hoan_hoc_phi")
    public String hoanHocPhi;
    @SerializedName("nguoi_xu_ly_id")
    public Integer nguoiXuLyId;
    @SerializedName("nguoi_xu_ly")
    public String nguoiXuLy;
    @SerializedName("da_dong")
    public String daDong;
    @SerializedName("con_ghi_danh")
    public boolean conGhiDanh;

    public boolean isPending() {
        return "ChoDuyet".equals(trangThai);
    }

    public boolean isApproved() {
        return "DaDuyet".equals(trangThai);
    }

    public boolean isRejected() {
        return "TuChoi".equals(trangThai);
    }
}
