package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.saola.quanly.R;
import com.saola.quanly.adapter.EnrollmentAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.PaymentHistory;
import com.saola.quanly.model.StudentDetail;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class StudentDetailActivity extends AppCompatActivity {
    public static final String EXTRA_ID = "hoc_vien_id";

    private SessionManager session;
    private int studentId;
    private TextView tvHoTen;
    private TextView tvTenDangNhap;
    private TextView tvNgaySinh;
    private TextView tvSoDienThoai;
    private TextView tvEmail;
    private TextView tvTrangThai;
    private TextView tvSoLop;
    private TextView tvEmptyEnrollments;
    private TextView tvSoPhieu, tvPaymentHistory;
    private ProgressBar progressBar;
    private EnrollmentAdapter adapter;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_student_detail);

        studentId = getIntent().getIntExtra(EXTRA_ID, 0);
        if (studentId <= 0) {
            finish();
            return;
        }

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Chi tiết học viên");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvHoTen = findViewById(R.id.tvHoTen);
        tvTenDangNhap = findViewById(R.id.tvTenDangNhap);
        tvNgaySinh = findViewById(R.id.tvNgaySinh);
        tvSoDienThoai = findViewById(R.id.tvSoDienThoai);
        tvEmail = findViewById(R.id.tvEmail);
        tvTrangThai = findViewById(R.id.tvTrangThai);
        tvSoLop = findViewById(R.id.tvSoLop);
        tvEmptyEnrollments = findViewById(R.id.tvEmptyEnrollments);
        tvSoPhieu = findViewById(R.id.tvSoPhieu);
        tvPaymentHistory = findViewById(R.id.tvPaymentHistory);
        progressBar = findViewById(R.id.progressBar);

        RecyclerView recyclerView = findViewById(R.id.rvEnrollments);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new EnrollmentAdapter();
        recyclerView.setAdapter(adapter);

        load();
        loadPayments();
    }

    /** Lịch sử đóng tiền của từng học viên (mã lớp, thời điểm, số tiền, hình thức, người thu). */
    private void loadPayments() {
        tvPaymentHistory.setText("Đang tải lịch sử đóng tiền...");
        ApiClient.getService().getStudentPayments(studentId).enqueue(new Callback<List<PaymentHistory>>() {
            @Override
            public void onResponse(Call<List<PaymentHistory>> call, Response<List<PaymentHistory>> response) {
                if (isFinishing() || isDestroyed()) return;
                if (response.isSuccessful() && response.body() != null) {
                    List<PaymentHistory> list = response.body();
                    tvSoPhieu.setText(list.size() + " phiếu");
                    if (list.isEmpty()) {
                        tvPaymentHistory.setText("Học viên chưa có phiếu thu nào.");
                        return;
                    }
                    StringBuilder sb = new StringBuilder();
                    int limit = Math.min(list.size(), 20);
                    for (int i = 0; i < limit; i++) {
                        PaymentHistory p = list.get(i);
                        if (i > 0) sb.append("\n");
                        sb.append("• ").append(FormatUtils.dateTime(p.thoiDiem))
                                .append(" • ").append(FormatUtils.money(p.soTien))
                                .append(" • ").append(FormatUtils.paymentMethodLabel(p.hinhThuc))
                                .append("\n   ").append(TextUtils.isEmpty(p.maLop) ? "--" : p.maLop)
                                .append(" – ").append(TextUtils.isEmpty(p.tenKhoaHoc) ? "--" : p.tenKhoaHoc);
                        if (!TextUtils.isEmpty(p.nguoiThu)) {
                            sb.append(" • Người thu: ").append(p.nguoiThu);
                        }
                    }
                    if (list.size() > limit) {
                        sb.append("\n… và ").append(list.size() - limit).append(" phiếu thu khác");
                    }
                    tvPaymentHistory.setText(sb.toString());
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    tvPaymentHistory.setText("Không tải được lịch sử đóng tiền: "
                            + ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<PaymentHistory>> call, Throwable t) {
                if (isFinishing() || isDestroyed()) return;
                tvPaymentHistory.setText("Không tải được lịch sử đóng tiền: "
                        + ApiUtils.networkMessage(t));
            }
        });
    }

    private void load() {
        progressBar.setVisibility(View.VISIBLE);
        ApiClient.getService().getStudentDetail(studentId).enqueue(new Callback<StudentDetail>() {
            @Override
            public void onResponse(Call<StudentDetail> call, Response<StudentDetail> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    bind(response.body());
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    Toast.makeText(StudentDetailActivity.this, ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<StudentDetail> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                Toast.makeText(StudentDetailActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void bind(StudentDetail item) {
        tvHoTen.setText(item.hoTen);
        tvTenDangNhap.setText("@" + (item.tenDangNhap == null ? "--" : item.tenDangNhap));
        tvNgaySinh.setText("Ngày sinh: " + FormatUtils.date(item.ngaySinh));
        tvSoDienThoai.setText("SĐT: " + (item.soDienThoai == null ? "--" : item.soDienThoai));
        tvEmail.setText("Email: " + (item.email == null ? "--" : item.email));
        boolean active = item.trangThai == null || item.trangThai;
        tvTrangThai.setText(active ? "Đang hoạt động" : "Đã khóa");
        tvTrangThai.setTextColor(getColor(active ? R.color.success : R.color.danger));
        tvSoLop.setText(item.soLop + " lớp đang học");
        adapter.setData(item.lop);
        tvEmptyEnrollments.setVisibility(item.lop == null || item.lop.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
