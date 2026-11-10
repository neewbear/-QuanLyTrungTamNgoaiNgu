package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DoanhThu {
    @SerializedName("khoa_hoc_id") public int khoaHocId;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("so_ghi_danh") public int soGhiDanh;
    @SerializedName("doanh_thu") public String doanhThu;
}
