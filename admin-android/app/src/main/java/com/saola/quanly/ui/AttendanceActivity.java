package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.saola.quanly.R;
import com.saola.quanly.adapter.AttendanceEditAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.BuoiHoc;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.model.DiemDanhItem;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class AttendanceActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_LOP_ID = "lop_id";

    private SessionManager session;
    private MaterialAutoCompleteTextView actLop, actBuoi;
    private TextView tvInfo, tvEmpty;
    private ProgressBar progressBar;
    private MaterialButton btnSave;
    private AttendanceEditAdapter adapter;

    private final List<LopHoc> classes = new ArrayList<>();
    private final List<BuoiHoc> sessions = new ArrayList<>();
    private LopHoc currentClass;
    private BuoiHoc currentSession;
    private int presetClassId;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_attendance);
        Log.d(TAG, "Mở màn hình điểm danh");

        presetClassId = getIntent().getIntExtra(EXTRA_LOP_ID, 0);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setNavigationOnClickListener(v -> finish());

        actLop = findViewById(R.id.actLop);
        actBuoi = findViewById(R.id.actBuoi);
        tvInfo = findViewById(R.id.tvInfo);
        tvEmpty = findViewById(R.id.tvEmpty);
        progressBar = findViewById(R.id.progressBar);
        btnSave = findViewById(R.id.btnSave);

        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new AttendanceEditAdapter();
        recyclerView.setAdapter(adapter);

        actBuoi.setOnItemClickListener((parent, view, position, id) -> {
            if (position >= 0 && position < sessions.size()) {
                currentSession = sessions.get(position);
                tvInfo.setText(currentSession.maLop + " • " + currentSession.ngay
                        + " • " + currentSession.tenPhong);
                loadAttendance();
            }
        });

        MaterialButton btnAllPresent = findViewById(R.id.btnAllPresent);
        btnAllPresent.setOnClickListener(v -> markAllPresent());
        btnSave.setOnClickListener(v -> saveAttendance());
        loadClasses();
    }

    private void loadClasses() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClasses(null).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    classes.clear();
                    User user = session.getUser();
                    for (LopHoc lop : response.body()) {
                        if (user != null && "GIAO_VIEN".equals(user.vaiTro)
                                && user.giaoVienId != null && lop.giaoVienId != user.giaoVienId) {
                            continue;
                        }
                        classes.add(lop);
                    }
                    List<String> names = new ArrayList<>();
                    for (LopHoc lop : classes) {
                        names.add(lop.maLop + " • " + lop.tenKhoaHoc);
                    }
                    actLop.setAdapter(new ArrayAdapter<>(AttendanceActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actLop.setOnItemClickListener((parent, view, position, id) -> {
                        if (position >= 0 && position < classes.size()) {
                            currentClass = classes.get(position);
                            actLop.setText(names.get(position), false);
                            loadSessions();
                        }
                    });
                    if (classes.isEmpty()) {
                        tvEmpty.setText("Không có lớp học phù hợp tài khoản");
                        tvEmpty.setVisibility(View.VISIBLE);
                        return;
                    }
                    int index = 0;
                    if (presetClassId > 0) {
                        for (int i = 0; i < classes.size(); i++) {
                            if (classes.get(i).id == presetClassId) {
                                index = i;
                                break;
                            }
                        }
                    }
                    currentClass = classes.get(index);
                    actLop.setText(names.get(index), false);
                    loadSessions();
                    Log.d(TAG, "Tải " + classes.size() + " lớp cho điểm danh");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void loadSessions() {
        if (currentClass == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        adapter.setData(new ArrayList<>());
        ApiClient.getService().getSessions(currentClass.id).enqueue(new Callback<List<BuoiHoc>>() {
            @Override
            public void onResponse(Call<List<BuoiHoc>> call, Response<List<BuoiHoc>> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    sessions.clear();
                    sessions.addAll(response.body());
                    List<String> labels = new ArrayList<>();
                    for (BuoiHoc b : sessions) {
                        labels.add(b.label() + " • " + FormatUtils.statusLabel(b.trangThai));
                    }
                    actBuoi.setAdapter(new ArrayAdapter<>(AttendanceActivity.this,
                            android.R.layout.simple_dropdown_item_1line, labels));
                    if (sessions.isEmpty()) {
                        tvEmpty.setText("Lớp chưa có buổi học. Hãy sinh buổi học trước.");
                        tvEmpty.setVisibility(View.VISIBLE);
                        tvInfo.setText("Chưa có buổi học");
                        return;
                    }
                    currentSession = sessions.get(0);
                    actBuoi.setText(labels.get(0), false);
                    tvInfo.setText(currentSession.maLop + " • " + currentSession.ngay
                            + " • " + currentSession.tenPhong);
                    loadAttendance();
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<BuoiHoc>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void loadAttendance() {
        if (currentClass == null || currentSession == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClassStudents(currentClass.id)
                .enqueue(new Callback<List<ClassStudent>>() {
                    @Override
                    public void onResponse(Call<List<ClassStudent>> call,
                                           Response<List<ClassStudent>> response) {
                        if (response.isSuccessful() && response.body() != null) {
                            List<ClassStudent> students = response.body();
                            loadExistingAttendance(students);
                        } else {
                            progressBar.setVisibility(View.GONE);
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<ClassStudent>> call, Throwable t) {
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void loadExistingAttendance(List<ClassStudent> students) {
        ApiClient.getService().getAttendance(currentSession.id)
                .enqueue(new Callback<List<DiemDanhItem>>() {
                    @Override
                    public void onResponse(Call<List<DiemDanhItem>> call,
                                           Response<List<DiemDanhItem>> response) {
                        progressBar.setVisibility(View.GONE);
                        Map<Integer, String> statuses = new HashMap<>();
                        if (response.isSuccessful() && response.body() != null) {
                            for (DiemDanhItem item : response.body()) {
                                statuses.put(item.hocVienId, item.trangThai);
                            }
                        }
                        List<DiemDanhItem> rows = new ArrayList<>();
                        for (ClassStudent student : students) {
                            DiemDanhItem row = new DiemDanhItem();
                            row.buoiHocId = currentSession.id;
                            row.hocVienId = student.hocVienId;
                            row.hoTen = student.hoTen;
                            row.trangThai = statuses.getOrDefault(student.hocVienId, "CoMat");
                            rows.add(row);
                        }
                        adapter.setData(rows);
                        tvEmpty.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
                        tvEmpty.setText("Lớp chưa có học viên đang học");
                        tvInfo.setText(currentSession.maLop + " • " + currentSession.ngay
                                + " • " + rows.size() + " học viên");
                        Log.d(TAG, "Điểm danh buổi " + currentSession.id + ": " + rows.size() + " học viên");
                    }

                    @Override
                    public void onFailure(Call<List<DiemDanhItem>> call, Throwable t) {
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void markAllPresent() {
        if (currentSession == null || adapter.getData().isEmpty()) {
            Toast.makeText(this, "Chưa có dữ liệu điểm danh", Toast.LENGTH_SHORT).show();
            return;
        }
        adapter.setAllStatus("CoMat");
        Toast.makeText(this, "Đã đánh dấu " + adapter.getData().size()
                + " học viên có mặt. Bấm Lưu điểm danh để hoàn tất.", Toast.LENGTH_LONG).show();
    }

    private void saveAttendance() {
        if (currentSession == null || adapter.getData().isEmpty()) {
            Toast.makeText(this, "Chưa có dữ liệu để lưu", Toast.LENGTH_SHORT).show();
            return;
        }
        List<Map<String, Object>> danhSach = new ArrayList<>();
        for (DiemDanhItem item : adapter.getData()) {
            Map<String, Object> row = new HashMap<>();
            row.put("hoc_vien_id", item.hocVienId);
            row.put("trang_thai", item.trangThai);
            danhSach.add(row);
        }
        Map<String, Object> body = new HashMap<>();
        body.put("buoi_hoc_id", currentSession.id);
        body.put("danh_sach", danhSach);

        progressBar.setVisibility(View.VISIBLE);
        btnSave.setEnabled(false);
        ApiClient.getService().saveAttendance(body).enqueue(new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                progressBar.setVisibility(View.GONE);
                btnSave.setEnabled(true);
                if (response.isSuccessful()) {
                    Toast.makeText(AttendanceActivity.this,
                            "Đã lưu điểm danh " + danhSach.size() + " học viên", Toast.LENGTH_SHORT).show();
                    Log.d(TAG, "Lưu điểm danh buổi " + currentSession.id);
                } else {
                    Toast.makeText(AttendanceActivity.this,
                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                btnSave.setEnabled(true);
                Toast.makeText(AttendanceActivity.this,
                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void showError(String message) {
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
