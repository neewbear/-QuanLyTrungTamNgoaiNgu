package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.util.Log;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.saola.quanly.R;
import com.saola.quanly.adapter.GradeEditAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.model.DauDiem;
import com.saola.quanly.model.DiemRow;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class GradeEntryActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_LOP_ID = "lop_id";

    private SessionManager session;
    private MaterialAutoCompleteTextView actLop, actDauDiem;
    private TextView tvInfo, tvEmpty;
    private ProgressBar progressBar;
    private MaterialButton btnSave, btnPublish;
    private GradeEditAdapter adapter;

    private final List<LopHoc> classes = new ArrayList<>();
    private final List<DauDiem> assessments = new ArrayList<>();
    private LopHoc currentClass;
    private DauDiem currentAssessment;
    private int presetClassId;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_grade_entry);
        Log.d(TAG, "Mở màn hình nhập điểm");

        presetClassId = getIntent().getIntExtra(EXTRA_LOP_ID, 0);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setNavigationOnClickListener(v -> finish());

        actLop = findViewById(R.id.actLop);
        actDauDiem = findViewById(R.id.actDauDiem);
        tvInfo = findViewById(R.id.tvInfo);
        tvEmpty = findViewById(R.id.tvEmpty);
        progressBar = findViewById(R.id.progressBar);
        btnSave = findViewById(R.id.btnSave);
        btnPublish = findViewById(R.id.btnPublish);

        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new GradeEditAdapter();
        recyclerView.setAdapter(adapter);

        actDauDiem.setOnItemClickListener((parent, view, position, id) -> {
            if (position >= 0 && position < assessments.size()) {
                currentAssessment = assessments.get(position);
                actDauDiem.setText(currentAssessment.label(), false);
                loadGrades();
            }
        });

        btnSave.setOnClickListener(v -> saveScores());
        btnPublish.setOnClickListener(v -> confirmPublish());
        loadClasses();
    }

    private void loadClasses() {
        progressBar.setVisibility(View.VISIBLE);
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
                    actLop.setAdapter(new ArrayAdapter<>(GradeEntryActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actLop.setOnItemClickListener((parent, view, position, id) -> {
                        if (position >= 0 && position < classes.size()) {
                            currentClass = classes.get(position);
                            actLop.setText(names.get(position), false);
                            loadAssessments();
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
                    loadAssessments();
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

    private void loadAssessments() {
        if (currentClass == null) return;
        progressBar.setVisibility(View.VISIBLE);
        adapter.setData(new ArrayList<>());
        ApiClient.getService().getAssessments(currentClass.khoaHocId)
                .enqueue(new Callback<List<DauDiem>>() {
                    @Override
                    public void onResponse(Call<List<DauDiem>> call, Response<List<DauDiem>> response) {
                        progressBar.setVisibility(View.GONE);
                        if (response.isSuccessful() && response.body() != null) {
                            assessments.clear();
                            assessments.addAll(response.body());
                            List<String> labels = new ArrayList<>();
                            for (DauDiem d : assessments) labels.add(d.label());
                            actDauDiem.setAdapter(new ArrayAdapter<>(GradeEntryActivity.this,
                                    android.R.layout.simple_dropdown_item_1line, labels));
                            if (assessments.isEmpty()) {
                                tvEmpty.setText("Khóa học chưa có đầu điểm");
                                tvEmpty.setVisibility(View.VISIBLE);
                                return;
                            }
                            currentAssessment = assessments.get(0);
                            actDauDiem.setText(labels.get(0), false);
                            loadGrades();
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<DauDiem>> call, Throwable t) {
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void loadGrades() {
        if (currentClass == null || currentAssessment == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClassStudents(currentClass.id)
                .enqueue(new Callback<List<ClassStudent>>() {
                    @Override
                    public void onResponse(Call<List<ClassStudent>> call,
                                           Response<List<ClassStudent>> response) {
                        if (response.isSuccessful() && response.body() != null) {
                            List<ClassStudent> students = response.body();
                            loadExistingGrades(students);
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

    private void loadExistingGrades(List<ClassStudent> students) {
        ApiClient.getService().getClassGrades(currentClass.id)
                .enqueue(new Callback<List<DiemRow>>() {
                    @Override
                    public void onResponse(Call<List<DiemRow>> call, Response<List<DiemRow>> response) {
                        progressBar.setVisibility(View.GONE);
                        Map<Integer, String> scores = new HashMap<>();
                        if (response.isSuccessful() && response.body() != null) {
                            for (DiemRow row : response.body()) {
                                if (row.dauDiemId == currentAssessment.id && row.diemSo != null) {
                                    scores.put(row.hocVienId, row.diemSo);
                                }
                            }
                        }
                        List<DiemRow> rows = new ArrayList<>();
                        for (ClassStudent student : students) {
                            DiemRow row = new DiemRow();
                            row.hocVienId = student.hocVienId;
                            row.hoTen = student.hoTen;
                            row.dauDiemId = currentAssessment.id;
                            row.diemSo = scores.get(student.hocVienId);
                            row.input = row.diemSo;
                            rows.add(row);
                        }
                        adapter.setData(rows);
                        tvEmpty.setText("Lớp chưa có học viên đang học");
                        tvEmpty.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
                        tvInfo.setText(currentAssessment.label() + " • " + rows.size() + " học viên");
                        Log.d(TAG, "Nhập điểm " + currentAssessment.ten + " cho " + rows.size() + " học viên");
                    }

                    @Override
                    public void onFailure(Call<List<DiemRow>> call, Throwable t) {
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void saveScores() {
        if (currentClass == null || currentAssessment == null) return;
        List<DiemRow> rows = adapter.getData();
        final List<DiemRow> toSave = new ArrayList<>();
        for (DiemRow row : rows) {
            String value = row.input == null ? "" : row.input.trim();
            if (TextUtils.isEmpty(value)) continue;
            double score;
            try {
                score = Double.parseDouble(value.replace(',', '.'));
            } catch (NumberFormatException e) {
                Toast.makeText(this, "Điểm của " + row.hoTen + " không phải số", Toast.LENGTH_LONG).show();
                return;
            }
            if (!Double.isFinite(score) || score < 0 || score > 10) {
                Toast.makeText(this, "Điểm của " + row.hoTen + " phải từ 0 đến 10", Toast.LENGTH_LONG).show();
                return;
            }
            toSave.add(row);
        }
        if (toSave.isEmpty()) {
            Toast.makeText(this, "Chưa nhập điểm nào", Toast.LENGTH_SHORT).show();
            return;
        }

        progressBar.setVisibility(View.VISIBLE);
        btnSave.setEnabled(false);
        saveAt(toSave, 0, 0);
    }

    private void saveAt(List<DiemRow> rows, int index, int success) {
        if (index >= rows.size()) {
            progressBar.setVisibility(View.GONE);
            btnSave.setEnabled(true);
            Toast.makeText(this, "Đã lưu " + success + "/" + rows.size() + " điểm", Toast.LENGTH_LONG).show();
            Log.d(TAG, "Lưu điểm thành công " + success + " dòng");
            loadGrades();
            return;
        }
        DiemRow row = rows.get(index);
        Map<String, Object> body = new HashMap<>();
        body.put("hoc_vien_id", row.hocVienId);
        body.put("lop_id", currentClass.id);
        body.put("dau_diem_id", currentAssessment.id);
        body.put("diem_so", Double.parseDouble(row.input.trim().replace(',', '.')));
        body.put("cong_bo", false);

        ApiClient.getService().saveScore(body).enqueue(new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                if (!response.isSuccessful()) {
                    progressBar.setVisibility(View.GONE);
                    btnSave.setEnabled(true);
                    Toast.makeText(GradeEntryActivity.this,
                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                    return;
                }
                saveAt(rows, index + 1, success + 1);
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                btnSave.setEnabled(true);
                Toast.makeText(GradeEntryActivity.this,
                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void confirmPublish() {
        if (currentClass == null || currentAssessment == null) return;
        new AlertDialog.Builder(this)
                .setTitle("Công bố điểm")
                .setMessage("Công bố điểm \"" + currentAssessment.ten + "\" cho lớp "
                        + currentClass.maLop + "? Học viên sẽ thấy điểm trên app Client.")
                .setPositiveButton("Công bố", (dialog, which) -> {
                    Map<String, Object> body = new HashMap<>();
                    body.put("lop_id", currentClass.id);
                    body.put("dau_diem_id", currentAssessment.id);
                    progressBar.setVisibility(View.VISIBLE);
                    ApiClient.getService().publishGrades(body).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            progressBar.setVisibility(View.GONE);
                            if (response.isSuccessful()) {
                                Toast.makeText(GradeEntryActivity.this,
                                        "Đã công bố điểm", Toast.LENGTH_SHORT).show();
                                Log.d(TAG, "Công bố điểm lớp " + currentClass.id);
                            } else {
                                Toast.makeText(GradeEntryActivity.this,
                                        ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                            }
                        }

                        @Override
                        public void onFailure(Call<Object> call, Throwable t) {
                            progressBar.setVisibility(View.GONE);
                            Toast.makeText(GradeEntryActivity.this,
                                    ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                        }
                    });
                })
                .setNegativeButton("Hủy", null)
                .show();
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
