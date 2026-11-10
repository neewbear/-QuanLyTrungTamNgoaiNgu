package com.trungtam.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.trungtam.quanly.R;
import com.trungtam.quanly.adapter.ClassStudentAdapter;
import com.trungtam.quanly.api.ApiClient;
import com.trungtam.quanly.api.ApiUtils;
import com.trungtam.quanly.model.ClassStudent;
import com.trungtam.quanly.model.LopHoc;
import com.trungtam.quanly.util.FormatUtils;
import com.trungtam.quanly.util.SessionManager;

import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ClassDetailActivity extends AppCompatActivity {
    public static final String EXTRA_ID = "lop_id";

    private SessionManager session;
    private int classId;
    private TextView tvMaLop;
    private TextView tvKhoaHoc;
    private TextView tvGiaoVien;
    private TextView tvPhong;
    private TextView tvThoiGian;
    private TextView tvLich;
    private TextView tvSiSo;
    private TextView tvTrangThai;
    private TextView tvStudentCount;
    private ProgressBar progressBar;
    private ClassStudentAdapter adapter;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_class_detail);

        classId = getIntent().getIntExtra(EXTRA_ID, 0);
        if (classId <= 0) {
            finish();
            return;
        }

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Chi tiết lớp học");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvMaLop = findViewById(R.id.tvMaLop);
        tvKhoaHoc = findViewById(R.id.tvKhoaHoc);
        tvGiaoVien = findViewById(R.id.tvGiaoVien);
        tvPhong = findViewById(R.id.tvPhong);
        tvThoiGian = findViewById(R.id.tvThoiGian);
        tvLich = findViewById(R.id.tvLich);
        tvSiSo = findViewById(R.id.tvSiSo);
        tvTrangThai = findViewById(R.id.tvTrangThai);
        tvStudentCount = findViewById(R.id.tvStudentCount);
        progressBar = findViewById(R.id.progressBar);

        RecyclerView recyclerView = findViewById(R.id.rvStudents);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new ClassStudentAdapter();
        recyclerView.setAdapter(adapter);

        loadDetail();
        loadStudents();
    }

    private void loadDetail() {
        progressBar.setVisibility(View.VISIBLE);
        ApiClient.getService().getClassDetail(classId).enqueue(new Callback<LopHoc>() {
            @Override
            public void onResponse(Call<LopHoc> call, Response<LopHoc> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    bind(response.body());
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    Toast.makeText(ClassDetailActivity.this, ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<LopHoc> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                Toast.makeText(ClassDetailActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void bind(LopHoc item) {
        tvMaLop.setText(item.maLop);
        tvKhoaHoc.setText(item.tenKhoaHoc);
        tvGiaoVien.setText("Giáo viên: " + (item.tenGiaoVien == null ? "--" : item.tenGiaoVien));
        tvPhong.setText("Phòng học: " + (item.tenPhong == null ? "--" : item.tenPhong));
        tvThoiGian.setText("Khai giảng: " + FormatUtils.date(item.khaiGiang)
                + "  •  Bế giảng: " + FormatUtils.date(item.beGiang));
        tvLich.setText("Lịch: " + formatSchedule(item));
        tvSiSo.setText("Sĩ số: " + item.soHocVien + "/" + item.siSoToiDa);
        tvTrangThai.setText("Trạng thái: " + FormatUtils.statusLabel(item.trangThai));
        tvTrangThai.setTextColor(FormatUtils.statusColor(this, item.trangThai));
    }

    private String formatSchedule(LopHoc item) {
        if (item.lich == null || item.lich.isEmpty()) return "Chưa xếp lịch";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < item.lich.size(); i++) {
            LopHoc.Lich row = item.lich.get(i);
            if (i > 0) sb.append(" • ");
            sb.append(FormatUtils.dayName(row.thuTrongTuan)).append(" ")
                    .append(FormatUtils.time(row.gioBatDau)).append("-")
                    .append(FormatUtils.time(row.gioKetThuc));
        }
        return sb.toString();
    }

    private void loadStudents() {
        ApiClient.getService().getClassStudents(classId).enqueue(new Callback<List<ClassStudent>>() {
            @Override
            public void onResponse(Call<List<ClassStudent>> call, Response<List<ClassStudent>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    adapter.setData(response.body());
                    tvStudentCount.setText("Học viên (" + response.body().size() + ")");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                }
            }

            @Override
            public void onFailure(Call<List<ClassStudent>> call, Throwable t) {
                Toast.makeText(ClassDetailActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
