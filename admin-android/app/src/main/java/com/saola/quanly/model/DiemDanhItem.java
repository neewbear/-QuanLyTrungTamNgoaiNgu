package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DiemDanhItem {
    @SerializedName("id") public int id;
    @SerializedName("buoi_hoc_id") public int buoiHocId;
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("ghi_chu") public String ghiChu;

    /** Gắn từ ClassStudent khi dựng danh sách điểm danh (không lấy trực tiếp từ JSON). */
    public transient boolean biKhoaHocPhi;
    public transient String conNo;
}
