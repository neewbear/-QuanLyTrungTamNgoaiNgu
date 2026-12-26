package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.util.Log;
import android.view.LayoutInflater;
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
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.ClassStudentAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.model.HocVien;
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

public class ClassDetailActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_ID = "lop_id";
    private static final int REQUEST_EDIT_CLASS = 201;

    private SessionManager session;
    private int classId;
    private boolean admin;
    private LopHoc currentClass;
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
    private MaterialButton btnGrades;
    private List<HocVien> allStudents = new ArrayList<>();

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_class_detail);
        Log.d(TAG, "Mở chi tiết lớp học");

        classId = getIntent().getIntExtra(EXTRA_ID, 0);
        if (classId <= 0) {
            finish();
            return;
        }
        User user = session.getUser();
        admin = user != null && "ADMIN".equals(user.vaiTro);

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
        adapter = new ClassStudentAdapter(this::confirmDeleteEnrollment);
        recyclerView.setAdapter(adapter);

        MaterialButton btnEditClass = findViewById(R.id.btnEditClass);
        MaterialButton btnEnroll = findViewById(R.id.btnEnroll);
        MaterialButton btnAttendance = findViewById(R.id.btnAttendance);
        btnGrades = findViewById(R.id.btnGrades);
        btnEditClass.setVisibility(admin ? View.VISIBLE : View.GONE);
        btnEnroll.setVisibility(admin ? View.VISIBLE : View.GONE);

        btnEditClass.setOnClickListener(v -> {
            Intent intent = new Intent(this, ClassFormActivity.class);
            intent.putExtra(ClassFormActivity.EXTRA_ID, classId);
            startActivityForResult(intent, REQUEST_EDIT_CLASS);
        });
        btnEnroll.setOnClickListener(v -> showEnrollDialog());
        btnAttendance.setOnClickListener(v -> {
            Intent intent = new Intent(this, AttendanceActivity.class);
            intent.putExtra(AttendanceActivity.EXTRA_LOP_ID, classId);
            startActivity(intent);
        });
        btnGrades.setOnClickListener(v -> {
            Intent intent = new Intent(this, GradeEntryActivity.class);
            intent.putExtra(GradeEntryActivity.EXTRA_LOP_ID, classId);
            startActivity(intent);
        });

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
                    currentClass = response.body();
                    bind(currentClass);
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
        boolean gradeLocked = "SAP_KHAI_GIANG".equals(item.trangThai) || "HUY".equals(item.trangThai);
        if (btnGrades != null) {
            btnGrades.setEnabled(!gradeLocked);
            btnGrades.setText(gradeLocked ? "Chưa mở" : "Nhập điểm");
        }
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
                    Log.d(TAG, "Lớp " + classId + " có " + response.body().size() + " ghi danh");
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

    private void showEnrollDialog() {
        if (currentClass != null && currentClass.soHocVien >= currentClass.siSoToiDa) {
            Toast.makeText(this, "Lớp đã đủ sĩ số " + currentClass.siSoToiDa, Toast.LENGTH_LONG).show();
            return;
        }
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_enroll, null, false);
        TextView tvInfo = view.findViewById(R.id.tvInfo);
        TextInputLayout tilHocVien = view.findViewById(R.id.tilHocVien);
        MaterialAutoCompleteTextView actHocVien = view.findViewById(R.id.actHocVien);
        tvInfo.setText("Lớp hiện có " + (currentClass == null ? "--" : currentClass.soHocVien + "/" + currentClass.siSoToiDa)
                + " học viên. Máy chủ sẽ chặn nếu vượt sĩ số.");

        if (allStudents.isEmpty()) {
            Toast.makeText(this, "Đang tải danh sách học viên...", Toast.LENGTH_SHORT).show();
            ApiClient.getService().getStudents(null).enqueue(new Callback<List<HocVien>>() {
                @Override
                public void onResponse(Call<List<HocVien>> call, Response<List<HocVien>> response) {
                    if (response.isSuccessful() && response.body() != null) {
                        allStudents = response.body();
                        showEnrollDialog();
                    } else {
                        Toast.makeText(ClassDetailActivity.this,
                                ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                    }
                }

                @Override
                public void onFailure(Call<List<HocVien>> call, Throwable t) {
                    Toast.makeText(ClassDetailActivity.this,
                            ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                }
            });
            return;
        }

        List<String> labels = new ArrayList<>();
        for (HocVien hv : allStudents) {
            labels.add(hv.hoTen + " • @" + hv.tenDangNhap);
        }
        actHocVien.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, labels));
        final int[] selectedStudentId = {0};
        actHocVien.setOnItemClickListener((parent, v, position, id) -> {
            selectedStudentId[0] = allStudents.get(position).id;
            tilHocVien.setError(null);
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Ghi danh học viên")
                .setView(view)
                .setPositiveButton("Ghi danh", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    tilHocVien.setError(null);
                    if (selectedStudentId[0] == 0 || TextUtils.isEmpty(actHocVien.getText())) {
                        tilHocVien.setError("Chọn học viên cần ghi danh");
                        return;
                    }
                    Map<String, Object> body = new HashMap<>();
                    body.put("hoc_vien_id", selectedStudentId[0]);
                    body.put("lop_id", classId);
                    ApiClient.getService().enrollStudent(body).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            if (response.isSuccessful()) {
                                dialog.dismiss();
                                Toast.makeText(ClassDetailActivity.this,
                                        "Đã ghi danh học viên", Toast.LENGTH_SHORT).show();
                                Log.d(TAG, "Ghi danh học viên " + selectedStudentId[0] + " vào lớp " + classId);
                                loadStudents();
                                loadDetail();
                            } else {
                                String message = ApiUtils.errorMessage(response);
                                tilHocVien.setError(message);
                                Toast.makeText(ClassDetailActivity.this, message, Toast.LENGTH_LONG).show();
                            }
                        }

                        @Override
                        public void onFailure(Call<Object> call, Throwable t) {
                            Toast.makeText(ClassDetailActivity.this,
                                    ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                        }
                    });
                }));
        dialog.show();
    }

    private void confirmDeleteEnrollment(ClassStudent item) {
        if (!admin) {
            Toast.makeText(this, "Chỉ ADMIN được hủy ghi danh", Toast.LENGTH_SHORT).show();
            return;
        }
        new AlertDialog.Builder(this)
                .setTitle("Xác nhận hủy ghi danh")
                .setMessage("Hủy ghi danh của \"" + item.hoTen + "\" khỏi lớp?\n"
                        + "Chỉ áp dụng khi học viên chưa đóng học phí. Nếu học viên gửi yêu cầu hủy kèm lý do, hãy duyệt ở mục \"Yêu cầu hủy đăng ký\" để hoàn học phí và xóa ghi danh.")
                .setPositiveButton("Hủy ghi danh", (dialog, which) ->
                        ApiClient.getService().deleteEnrollment(item.ghiDanhId)
                                .enqueue(new Callback<Object>() {
                                    @Override
                                    public void onResponse(Call<Object> call, Response<Object> response) {
                                        if (response.isSuccessful()) {
                                            Toast.makeText(ClassDetailActivity.this,
                                                    "Đã hủy ghi danh của " + item.hoTen,
                                                    Toast.LENGTH_SHORT).show();
                                            Log.d(TAG, "Xóa ghi danh " + item.ghiDanhId);
                                            loadStudents();
                                            loadDetail();
                                        } else {
                                            Toast.makeText(ClassDetailActivity.this,
                                                    ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                        }
                                    }

                                    @Override
                                    public void onFailure(Call<Object> call, Throwable t) {
                                        Toast.makeText(ClassDetailActivity.this,
                                                ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                                    }
                                }))
                .setNegativeButton("Đóng", null)
                .show();
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQUEST_EDIT_CLASS && resultCode == RESULT_OK) {
            loadDetail();
            loadStudents();
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session != null && !session.isLoggedIn()) {
            goLogin();
        }
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
