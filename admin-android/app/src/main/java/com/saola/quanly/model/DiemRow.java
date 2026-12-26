package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DiemRow {
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("dau_diem_id") public int dauDiemId;
    @SerializedName("ten") public String ten;
    @SerializedName("he_so") public String heSo;
    @SerializedName("diem_so") public String diemSo;
    @SerializedName("cong_bo") public boolean congBo;
    @SerializedName("hoc_phi") public String hocPhi;
    @SerializedName("con_no") public String conNo;
    @SerializedName("bi_khoa_hoc_phi") public boolean biKhoaHocPhi;
    @SerializedName("du_dieu_kien_hoc") public boolean duDieuKienHoc;

    /** Giá trị người dùng đang nhập trên form (không lấy từ JSON). */
    public String input;

    /** Điểm đã công bố và người dùng hiện tại không được sửa (không lấy từ JSON). */
    public transient boolean chiDoc;
}
