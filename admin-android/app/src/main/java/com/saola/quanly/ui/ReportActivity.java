package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.saola.quanly.R;
import com.saola.quanly.adapter.AttendanceAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.ChuyenCan;
import com.saola.quanly.model.DiemTrungBinh;
import com.saola.quanly.model.DoanhThu;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;
import com.saola.quanly.view.SimpleBarChart;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ReportActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private TextView tvTongDoanhThu;
    private TextView tvChuyenCanTrungBinh;
    private TextView tvEmptyAttendance;
    private TextView tvAvgScores;
    private ProgressBar progressBar;
    private SimpleBarChart chartRevenue;
    private AttendanceAdapter adapter;
    private List<DiemTrungBinh> averageScores = new ArrayList<>();

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_report);
        Log.d(TAG, "Mở màn hình báo cáo thống kê");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Báo cáo thống kê");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvTongDoanhThu = findViewById(R.id.tvTongDoanhThu);
        tvChuyenCanTrungBinh = findViewById(R.id.tvChuyenCanTrungBinh);
        tvEmptyAttendance = findViewById(R.id.tvEmptyAttendance);
        tvAvgScores = findViewById(R.id.tvAvgScores);
        progressBar = findViewById(R.id.progressBar);
        chartRevenue = findViewById(R.id.chartRevenue);
        MaterialButton btnViewAvgScores = findViewById(R.id.btnViewAvgScores);
        btnViewAvgScores.setOnClickListener(v -> showAverageScoresDialog());

        RecyclerView recyclerView = findViewById(R.id.rvAttendance);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new AttendanceAdapter();
        recyclerView.setAdapter(adapter);

        loadRevenue();
        loadAttendance();
        loadAverageScores();
    }

    private void loadAverageScores() {
        ApiClient.getService().getAverageScores().enqueue(new Callback<List<DiemTrungBinh>>() {
            @Override
            public void onResponse(Call<List<DiemTrungBinh>> call, Response<List<DiemTrungBinh>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    averageScores = response.body();
                    StringBuilder sb = new StringBuilder();
                    int limit = Math.min(5, averageScores.size());
                    for (int i = 0; i < limit; i++) {
                        DiemTrungBinh item = averageScores.get(i);
                        sb.append("• ").append(item.tenGiaoVien).append(": ")
                                .append(item.diemTrungBinh == null ? "chưa có điểm" : item.diemTrungBinh)
                                .append(" (").append(item.soDiem).append(" đầu điểm)\n");
                    }
                    if (averageScores.isEmpty()) sb.append("Chưa có dữ liệu điểm");
                    tvAvgScores.setText(sb.toString().trim());
                    Log.d(TAG, "Tải điểm trung bình của " + averageScores.size() + " giáo viên");
                } else {
                    tvAvgScores.setText("Không tải được báo cáo điểm trung bình");
                }
            }

            @Override
            public void onFailure(Call<List<DiemTrungBinh>> call, Throwable t) {
                tvAvgScores.setText("Lỗi kết nối: " + ApiUtils.networkMessage(t));
            }
        });
    }

    private void showAverageScoresDialog() {
        if (averageScores.isEmpty()) {
            Toast.makeText(this, "Chưa có dữ liệu điểm trung bình", Toast.LENGTH_SHORT).show();
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (DiemTrungBinh item : averageScores) {
            sb.append(item.tenGiaoVien)
                    .append(" • ").append(item.soLop).append(" lớp")
                    .append(" • ").append(item.soDiem).append(" điểm")
                    .append(" • TB: ").append(item.diemTrungBinh == null ? "--" : item.diemTrungBinh)
                    .append("\n");
        }
        new AlertDialog.Builder(this)
                .setTitle("Điểm trung bình theo giáo viên")
                .setMessage(sb.toString().trim())
                .setPositiveButton("Đóng", null)
                .show();
    }

    private void loadRevenue() {
        progressBar.setVisibility(View.VISIBLE);
        ApiClient.getService().getRevenue().enqueue(new Callback<List<DoanhThu>>() {
            @Override
            public void onResponse(Call<List<DoanhThu>> call, Response<List<DoanhThu>> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    double total = 0;
                    List<SimpleBarChart.Bar> bars = new ArrayList<>();
                    for (DoanhThu item : response.body()) {
                        double value = FormatUtils.parseDouble(item.doanhThu);
                        total += value;
                        bars.add(new SimpleBarChart.Bar(item.tenKhoaHoc, value));
                    }
                    tvTongDoanhThu.setText(FormatUtils.money(total));
                    chartRevenue.setData(bars);
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    tvTongDoanhThu.setText("Không có quyền xem");
                }
            }

            @Override
            public void onFailure(Call<List<DoanhThu>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                Toast.makeText(ReportActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void loadAttendance() {
        ApiClient.getService().getAttendanceReport(null, null).enqueue(new Callback<List<ChuyenCan>>() {
            @Override
            public void onResponse(Call<List<ChuyenCan>> call, Response<List<ChuyenCan>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    adapter.setData(response.body());
                    tvEmptyAttendance.setVisibility(response.body().isEmpty() ? View.VISIBLE : View.GONE);
                    double sum = 0;
                    int count = 0;
                    for (ChuyenCan item : response.body()) {
                        if (item.tyLeChuyenCan != null) {
                            sum += FormatUtils.parseDouble(item.tyLeChuyenCan);
                            count++;
                        }
                    }
                    double avg = count == 0 ? 0 : sum / count;
                    tvChuyenCanTrungBinh.setText(String.format(Locale.US, "%.1f%%", avg));
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                }
            }

            @Override
            public void onFailure(Call<List<ChuyenCan>> call, Throwable t) {
                Toast.makeText(ReportActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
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
