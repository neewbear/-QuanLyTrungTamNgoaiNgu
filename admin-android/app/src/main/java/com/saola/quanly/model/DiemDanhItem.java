package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DiemDanhItem {
    @SerializedName("id") public int id;
    @SerializedName("buoi_hoc_id") public int buoiHocId;
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("ghi_chu") public String ghiChu;
}
