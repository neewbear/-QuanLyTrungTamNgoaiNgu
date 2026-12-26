package com.saola.quanly.api;

import com.saola.quanly.model.Assignment;
import com.saola.quanly.model.AssignmentGrading;
import com.saola.quanly.model.BuoiHoc;
import com.saola.quanly.model.ChuyenCan;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.model.CongNo;
import com.saola.quanly.model.Dashboard;
import com.saola.quanly.model.DauDiem;
import com.saola.quanly.model.DiemDanhItem;
import com.saola.quanly.model.DiemRow;
import com.saola.quanly.model.DiemTrungBinh;
import com.saola.quanly.model.DoanhThu;
import com.saola.quanly.model.DonGiaThuLao;
import com.saola.quanly.model.GiaoVien;
import com.saola.quanly.model.HocVien;
import com.saola.quanly.model.KhoaHoc;
import com.saola.quanly.model.LichDay;
import com.saola.quanly.model.LoginRequest;
import com.saola.quanly.model.LoginResponse;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.Material;
import com.saola.quanly.model.MonHoc;
import com.saola.quanly.model.News;
import com.saola.quanly.model.Notice;
import com.saola.quanly.model.PaymentHistory;
import com.saola.quanly.model.PhongHoc;
import com.saola.quanly.model.StudentDetail;
import com.saola.quanly.model.SupportRequest;
import com.saola.quanly.model.ThuLao;
import com.saola.quanly.model.YeuCauHuyDangKy;

import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.DELETE;
import retrofit2.http.GET;
import retrofit2.http.PATCH;
import retrofit2.http.POST;
import retrofit2.http.PUT;
import retrofit2.http.Path;
import retrofit2.http.Query;

public interface ApiService {
    @POST("auth/dang-nhap")
    Call<LoginResponse> login(@Body LoginRequest body);

    @POST("auth/doi-mat-khau")
    Call<Object> changePassword(@Body Map<String, Object> body);

    @GET("dashboard")
    Call<Dashboard> dashboard();

    @GET("khoa-hoc")
    Call<List<KhoaHoc>> getCourses();

    @POST("khoa-hoc")
    Call<Object> createCourse(@Body Map<String, Object> body);

    @PUT("khoa-hoc/{id}")
    Call<Object> updateCourse(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("khoa-hoc/{id}")
    Call<Object> deleteCourse(@Path("id") int id);

    @GET("mon-hoc")
    Call<List<MonHoc>> getSubjects();

    @GET("phong-hoc")
    Call<List<PhongHoc>> getRooms();

    @GET("giao-vien")
    Call<List<GiaoVien>> getTeachers();

    @POST("giao-vien")
    Call<Object> createTeacher(@Body Map<String, Object> body);

    @PUT("giao-vien/{id}")
    Call<Object> updateTeacher(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("giao-vien/{id}")
    Call<Object> deleteTeacher(@Path("id") int id);

    @GET("giao-vien/{id}/lich-day")
    Call<List<LichDay>> getTeacherSchedule(@Path("id") int id);

    @GET("giao-vien/{id}/thu-lao")
    Call<ThuLao> getTeacherSalary(@Path("id") int id);

    @GET("giao-vien/don-gia-thu-lao")
    Call<List<DonGiaThuLao>> getSalaryRates();

    @PUT("giao-vien/don-gia-thu-lao")
    Call<Object> updateSalaryRates(@Body Map<String, Object> body);

    @DELETE("giao-vien/don-gia-thu-lao/{id}")
    Call<Object> deleteSalaryRate(@Path("id") int id);

    @GET("khoa-hoc/{id}/lop")
    Call<List<LopHoc>> getCourseClasses(@Path("id") int courseId);

    @GET("lop-hoc")
    Call<List<LopHoc>> getClasses(@Query("conCho") String conCho);

    @GET("lop-hoc/{id}")
    Call<LopHoc> getClassDetail(@Path("id") int id);

    @GET("lop-hoc/{id}/hoc-vien")
    Call<List<ClassStudent>> getClassStudents(@Path("id") int id);

    @POST("lop-hoc")
    Call<Object> createClass(@Body Map<String, Object> body);

    @PUT("lop-hoc/{id}")
    Call<Object> updateClass(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("lop-hoc/{id}")
    Call<Object> deleteClass(@Path("id") int id);

    @GET("hoc-vien")
    Call<List<HocVien>> getStudents(@Query("q") String q);

    @GET("hoc-vien/{id}")
    Call<StudentDetail> getStudentDetail(@Path("id") int id);

    @GET("hoc-vien/{id}/lich-su-dong-tien")
    Call<List<PaymentHistory>> getStudentPayments(@Path("id") int id);

    @POST("hoc-vien/ghi-danh")
    Call<Object> enrollStudent(@Body Map<String, Object> body);

    @DELETE("hoc-vien/ghi-danh/{id}")
    Call<Object> deleteEnrollment(@Path("id") int id);

    @GET("buoi-hoc")
    Call<List<BuoiHoc>> getSessions(@Query("lop") Integer lopId);

    @GET("diem-danh")
    Call<List<DiemDanhItem>> getAttendance(@Query("buoi_hoc_id") int buoiHocId);

    @POST("diem-danh")
    Call<Object> saveAttendance(@Body Map<String, Object> body);

    @GET("dau-diem")
    Call<List<DauDiem>> getAssessments(@Query("khoaHoc") Integer khoaHocId);

    @GET("diem/lop/{id}/bang-diem")
    Call<List<DiemRow>> getClassGrades(@Path("id") int classId);

    @POST("diem")
    Call<Object> saveScore(@Body Map<String, Object> body);

    @PATCH("diem/cong-bo")
    Call<Object> publishGrades(@Body Map<String, Object> body);

    @GET("cong-no")
    Call<List<CongNo>> getDebts(@Query("lop") Integer lopId);

    @POST("phieu-thu")
    Call<Object> createReceipt(@Body Map<String, Object> body);

    @GET("yeu-cau-huy")
    Call<List<YeuCauHuyDangKy>> getCancelRequests(@Query("trang_thai") String trangThai);

    @POST("yeu-cau-huy/{id}/duyet")
    Call<Object> approveCancelRequest(@Path("id") int id, @Body Map<String, Object> body);

    @POST("yeu-cau-huy/{id}/tu-choi")
    Call<Object> rejectCancelRequest(@Path("id") int id, @Body Map<String, Object> body);

    @GET("phieu-thu")
    Call<List<PaymentHistory>> getReceipts(@Query("hoc_vien") Integer hocVienId);

    @GET("bao-cao/doanh-thu")
    Call<List<DoanhThu>> getRevenue();

    @GET("bao-cao/chuyen-can")
    Call<List<ChuyenCan>> getAttendanceReport(@Query("tu") String tu, @Query("den") String den);

    @GET("bao-cao/diem-trung-binh")
    Call<List<DiemTrungBinh>> getAverageScores();

    // ----- Quản trị nội dung lớp (thông báo, hỗ trợ, tài liệu, bài tập, tin tức) -----
    @GET("thong-bao")
    Call<List<Notice>> getAdminNotices(@Query("lop") Integer lopId);

    @POST("thong-bao")
    Call<Object> createNotice(@Body Map<String, Object> body);

    @DELETE("thong-bao/{id}")
    Call<Object> deleteNotice(@Path("id") int id);

    @GET("ho-tro")
    Call<List<SupportRequest>> getSupportRequests(@Query("trang_thai") String trangThai, @Query("q") String q);

    @PATCH("ho-tro/{id}/xu-ly")
    Call<SupportRequest> processSupportRequest(@Path("id") int id, @Body Map<String, Object> body);

    @GET("tai-lieu")
    Call<List<Material>> getAdminMaterials(@Query("lop") Integer lopId);

    @POST("tai-lieu")
    Call<Object> createMaterial(@Body Map<String, Object> body);

    @PUT("tai-lieu/{id}")
    Call<Object> updateMaterial(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("tai-lieu/{id}")
    Call<Object> deleteMaterial(@Path("id") int id);

    @GET("bai-tap")
    Call<List<Assignment>> getAdminAssignments(@Query("lop") Integer lopId);

    @POST("bai-tap")
    Call<Object> createAssignment(@Body Map<String, Object> body);

    @PUT("bai-tap/{id}")
    Call<Object> updateAssignment(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("bai-tap/{id}")
    Call<Object> deleteAssignment(@Path("id") int id);

    @GET("bai-tap/{id}/bai-lam")
    Call<AssignmentGrading> getAssignmentSubmissions(@Path("id") int id);

    @PATCH("bai-tap/bai-lam/{id}/cham")
    Call<Object> gradeSubmission(@Path("id") int id, @Body Map<String, Object> body);

    @GET("tin-tuc")
    Call<List<News>> getAdminNews(@Query("q") String q);

    @POST("tin-tuc")
    Call<Object> createNews(@Body Map<String, Object> body);

    @PUT("tin-tuc/{id}")
    Call<Object> updateNews(@Path("id") int id, @Body Map<String, Object> body);

    @DELETE("tin-tuc/{id}")
    Call<Object> deleteNews(@Path("id") int id);
}
