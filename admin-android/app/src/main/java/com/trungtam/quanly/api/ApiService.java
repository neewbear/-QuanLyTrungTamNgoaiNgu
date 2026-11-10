package com.trungtam.quanly.api;

import com.trungtam.quanly.model.ChuyenCan;
import com.trungtam.quanly.model.ClassStudent;
import com.trungtam.quanly.model.Dashboard;
import com.trungtam.quanly.model.DoanhThu;
import com.trungtam.quanly.model.HocVien;
import com.trungtam.quanly.model.LoginRequest;
import com.trungtam.quanly.model.LoginResponse;
import com.trungtam.quanly.model.LopHoc;
import com.trungtam.quanly.model.StudentDetail;

import java.util.List;

import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.GET;
import retrofit2.http.POST;
import retrofit2.http.Path;
import retrofit2.http.Query;

public interface ApiService {
    @POST("auth/dang-nhap")
    Call<LoginResponse> login(@Body LoginRequest body);

    @GET("dashboard")
    Call<Dashboard> dashboard();

    @GET("lop-hoc")
    Call<List<LopHoc>> getClasses(@Query("conCho") String conCho);

    @GET("lop-hoc/{id}")
    Call<LopHoc> getClassDetail(@Path("id") int id);

    @GET("lop-hoc/{id}/hoc-vien")
    Call<List<ClassStudent>> getClassStudents(@Path("id") int id);

    @GET("hoc-vien")
    Call<List<HocVien>> getStudents(@Query("q") String q);

    @GET("hoc-vien/{id}")
    Call<StudentDetail> getStudentDetail(@Path("id") int id);

    @GET("bao-cao/doanh-thu")
    Call<List<DoanhThu>> getRevenue();

    @GET("bao-cao/chuyen-can")
    Call<List<ChuyenCan>> getAttendance(@Query("tu") String tu, @Query("den") String den);
}
