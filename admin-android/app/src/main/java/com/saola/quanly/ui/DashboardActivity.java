package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.saola.quanly.R;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.Dashboard;
import com.saola.quanly.model.DoanhThu;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;
import com.saola.quanly.view.SimpleBarChart;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class DashboardActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private TextView tvHello;
    private TextView tvRole;
    private TextView tvStudents;
    private TextView tvTeachers;
    private TextView tvCourses;
    private TextView tvClasses;
    private TextView tvRevenue;
    private TextView tvAttendance;
    private SimpleBarChart chartRevenue;
    private SwipeRefreshLayout swipeRefresh;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_dashboard);

        tvHello = findViewById(R.id.tvHello);
        tvRole = findViewById(R.id.tvRole);
        tvStudents = findViewById(R.id.tvStudents);
        tvTeachers = findViewById(R.id.tvTeachers);
        tvCourses = findViewById(R.id.tvCourses);
        tvClasses = findViewById(R.id.tvClasses);
        tvRevenue = findViewById(R.id.tvRevenue);
        tvAttendance = findViewById(R.id.tvAttendance);
        chartRevenue = findViewById(R.id.chartRevenue);
        swipeRefresh = findViewById(R.id.swipeRefresh);

        User user = session.getUser();
        boolean admin = user != null && "ADMIN".equals(user.vaiTro);
        if (user != null) {
            tvHello.setText("Xin chào, " + (user.hoTen == null ? user.tenDangNhap : user.hoTen));
            tvRole.setText(admin ? "Quản trị viên • Toàn hệ thống"
                    : "Giáo viên • Lớp được phân công");
        }
        Log.d(TAG, "Mở tổng quan với vai trò " + (user == null ? "?" : user.vaiTro));

        MaterialButton btnClasses = findViewById(R.id.btnClasses);
        MaterialButton btnStudents = findViewById(R.id.btnStudents);
        MaterialButton btnReports = findViewById(R.id.btnReports);
        MaterialButton btnProfile = findViewById(R.id.btnProfile);
        MaterialButton btnCourses = findViewById(R.id.btnCourses);
        MaterialButton btnTeachers = findViewById(R.id.btnTeachers);
        MaterialButton btnAttendance = findViewById(R.id.btnAttendance);
        MaterialButton btnGrades = findViewById(R.id.btnGrades);
        MaterialButton btnTuition = findViewById(R.id.btnTuition);

        btnClasses.setOnClickListener(v -> startActivity(new Intent(this, ClassListActivity.class)));
        btnStudents.setOnClickListener(v -> startActivity(new Intent(this, StudentListActivity.class)));
        btnReports.setOnClickListener(v -> startActivity(new Intent(this, ReportActivity.class)));
        btnProfile.setOnClickListener(v -> startActivity(new Intent(this, ProfileActivity.class)));
        btnCourses.setOnClickListener(v -> startActivity(new Intent(this, CourseListActivity.class)));
        btnTeachers.setOnClickListener(v -> startActivity(new Intent(this, TeacherListActivity.class)));
        btnAttendance.setOnClickListener(v -> startActivity(new Intent(this, AttendanceActivity.class)));
        btnGrades.setOnClickListener(v -> startActivity(new Intent(this, GradeEntryActivity.class)));
        btnTuition.setOnClickListener(v -> startActivity(new Intent(this, TuitionActivity.class)));

        // Giáo viên chỉ thấy chức năng nghiệp vụ của mình, không thấy quản lý khóa học/giáo viên/học phí.
        findViewById(R.id.rowAdmin1).setVisibility(admin ? View.VISIBLE : View.GONE);
        btnTuition.setVisibility(admin ? View.VISIBLE : View.GONE);

        loadDashboard();
        loadRevenue();
        swipeRefresh.setOnRefreshListener(() -> {
            loadDashboard();
            loadRevenue();
        });
    }

    private void loadDashboard() {
        ApiClient.getService().dashboard().enqueue(new Callback<Dashboard>() {
            @Override
            public void onResponse(Call<Dashboard> call, Response<Dashboard> response) {
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    Dashboard data = response.body();
                    tvStudents.setText(String.valueOf(data.tongHocVien));
                    tvTeachers.setText(String.valueOf(data.tongGiaoVien));
                    tvCourses.setText(String.valueOf(data.tongKhoaHoc));
                    tvClasses.setText(String.valueOf(data.lopDangMo));
                    tvRevenue.setText(FormatUtils.money(data.doanhThuThang));
                    tvAttendance.setText(String.format(Locale.US, "%.1f%%",
                            FormatUtils.parseDouble(data.tyLeChuyenCan)));
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    Toast.makeText(DashboardActivity.this, ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<Dashboard> call, Throwable t) {
                swipeRefresh.setRefreshing(false);
                Toast.makeText(DashboardActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void loadRevenue() {
        ApiClient.getService().getRevenue().enqueue(new Callback<List<DoanhThu>>() {
            @Override
            public void onResponse(Call<List<DoanhThu>> call, Response<List<DoanhThu>> response) {
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    List<SimpleBarChart.Bar> bars = new ArrayList<>();
                    for (DoanhThu item : response.body()) {
                        bars.add(new SimpleBarChart.Bar(item.tenKhoaHoc, FormatUtils.parseDouble(item.doanhThu)));
                    }
                    chartRevenue.setData(bars);
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                }
            }

            @Override
            public void onFailure(Call<List<DoanhThu>> call, Throwable t) {
                swipeRefresh.setRefreshing(false);
                // Không chặn dashboard nếu báo cáo doanh thu lỗi.
            }
        });
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session != null && !session.isLoggedIn()) {
            goLogin();
        }
    }
}
