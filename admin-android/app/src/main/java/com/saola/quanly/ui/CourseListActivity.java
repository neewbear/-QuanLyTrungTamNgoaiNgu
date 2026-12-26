package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.ImageButton;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.CourseAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.KhoaHoc;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.MonHoc;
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

public class CourseListActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private CourseAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private RecyclerView recyclerView;
    private ProgressBar progressBar;
    private TextView tvEmpty;
    private List<MonHoc> subjects = new ArrayList<>();
    private boolean admin;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        User user = session.getUser();
        admin = user != null && "ADMIN".equals(user.vaiTro);

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình quản lý khóa học");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Quản lý khóa học");
        toolbar.setNavigationOnClickListener(v -> finish());
        ((TextView) findViewById(R.id.tvSubtitle))
                .setText("Chạm để xem lớp trong khóa & mô tả • Giữ lâu để xóa");

        swipeRefresh = findViewById(R.id.swipeRefresh);
        recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setVisibility(admin ? View.VISIBLE : View.GONE);
        fabAdd.setText("Thêm khóa học");

        adapter = new CourseAdapter(new CourseAdapter.Listener() {
            @Override
            public void onClick(KhoaHoc item) {
                showCourseDetail(item);
            }

            @Override
            public void onLongClick(KhoaHoc item) {
                if (admin) confirmDelete(item);
                else Toast.makeText(CourseListActivity.this,
                        "Chỉ ADMIN được xóa khóa học", Toast.LENGTH_SHORT).show();
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);

        swipeRefresh.setOnRefreshListener(this::loadCourses);
        fabAdd.setOnClickListener(v -> showCourseDialog(null));

        loadSubjects();
        loadCourses();
    }

    private void loadSubjects() {
        ApiClient.getService().getSubjects().enqueue(new Callback<List<MonHoc>>() {
            @Override
            public void onResponse(Call<List<MonHoc>> call, Response<List<MonHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    subjects = response.body();
                }
            }

            @Override
            public void onFailure(Call<List<MonHoc>> call, Throwable t) {
                Log.e(TAG, "Không tải được môn học", t);
            }
        });
    }

    private void loadCourses() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getCourses().enqueue(new Callback<List<KhoaHoc>>() {
            @Override
            public void onResponse(Call<List<KhoaHoc>> call, Response<List<KhoaHoc>> response) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    adapter.setData(response.body());
                    tvEmpty.setText("Chưa có khóa học. Bấm Thêm khóa học để tạo mới.");
                    tvEmpty.setVisibility(response.body().isEmpty() ? View.VISIBLE : View.GONE);
                    Log.d(TAG, "Tải " + response.body().size() + " khóa học");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<KhoaHoc>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void showError(String message) {
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private String buildCourseSummary(KhoaHoc item) {
        StringBuilder sb = new StringBuilder();
        sb.append("Môn: ").append(item.tenMon == null ? "--" : item.tenMon);
        if (!TextUtils.isEmpty(item.trinhDo)) sb.append(" • Trình độ: ").append(item.trinhDo);
        sb.append("\nSố buổi: ").append(item.soBuoi)
                .append(" • Học phí: ").append(FormatUtils.money(item.hocPhi))
                .append("\nSố lớp: ").append(item.soLop);
        if (!TextUtils.isEmpty(item.moTa)) sb.append("\nMô tả: ").append(item.moTa);
        return sb.toString();
    }

    private String buildClassesText(List<LopHoc> classes) {
        if (classes == null || classes.isEmpty()) return "LỚP TRONG KHÓA: chưa có lớp nào.";
        StringBuilder sb = new StringBuilder("LỚP TRONG KHÓA (").append(classes.size()).append("):");
        for (LopHoc lop : classes) {
            sb.append("\n• ").append(lop.maLop)
                    .append(" • ").append(lop.tenGiaoVien == null ? "--" : lop.tenGiaoVien)
                    .append(" • ").append(FormatUtils.date(lop.khaiGiang))
                    .append(" → ").append(FormatUtils.date(lop.beGiang))
                    .append(" • ").append(FormatUtils.statusLabel(lop.trangThai))
                    .append(" • ").append(lop.soHocVien).append("/").append(lop.siSoToiDa).append(" HV")
                    .append(" • HS ").append(lop.heSoKhoText());
        }
        return sb.toString();
    }

    private void showCourseDetail(KhoaHoc item) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this)
                .setTitle(item.ten)
                .setMessage(buildCourseSummary(item) + "\n\nLỚP TRONG KHÓA: đang tải...")
                .setNegativeButton("Đóng", null);
        if (admin) {
            builder.setPositiveButton("Sửa", (dialog, which) -> showCourseDialog(item));
        }
        AlertDialog dialog = builder.create();
        dialog.show();
        ApiClient.getService().getCourseClasses(item.id).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                if (!dialog.isShowing() || isFinishing() || isDestroyed()) return;
                if (response.isSuccessful() && response.body() != null) {
                    dialog.setMessage(buildCourseSummary(item) + "\n\n" + buildClassesText(response.body()));
                } else if (response.code() == 401) {
                    session.logout();
                    dialog.dismiss();
                    goLogin();
                } else {
                    dialog.setMessage(buildCourseSummary(item)
                            + "\n\nKhông tải được danh sách lớp: " + ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                if (!dialog.isShowing() || isFinishing() || isDestroyed()) return;
                dialog.setMessage(buildCourseSummary(item)
                        + "\n\nKhông tải được danh sách lớp: " + ApiUtils.networkMessage(t));
            }
        });
    }

    private void showCourseDialog(KhoaHoc editing) {
        if (subjects.isEmpty()) {
            Toast.makeText(this, "Đang tải danh sách môn học, thử lại sau", Toast.LENGTH_SHORT).show();
            loadSubjects();
            return;
        }
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_course, null, false);
        TextInputLayout tilTen = view.findViewById(R.id.tilTen);
        TextInputLayout tilMon = view.findViewById(R.id.tilMon);
        TextInputLayout tilMoTa = view.findViewById(R.id.tilMoTa);
        TextInputLayout tilSoBuoi = view.findViewById(R.id.tilSoBuoi);
        TextInputLayout tilHocPhi = view.findViewById(R.id.tilHocPhi);
        TextInputEditText edtTen = view.findViewById(R.id.edtTen);
        MaterialAutoCompleteTextView actMon = view.findViewById(R.id.actMon);
        TextInputEditText edtTrinhDo = view.findViewById(R.id.edtTrinhDo);
        TextInputEditText edtMoTa = view.findViewById(R.id.edtMoTa);
        TextInputEditText edtSoBuoi = view.findViewById(R.id.edtSoBuoi);
        TextInputEditText edtHocPhi = view.findViewById(R.id.edtHocPhi);

        List<String> names = new ArrayList<>();
        for (MonHoc m : subjects) names.add(m.ten);
        actMon.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_dropdown_item_1line, names));

        final int[] selectedMonId = {subjects.get(0).id};
        actMon.setOnItemClickListener((parent, v, position, id) -> {
            selectedMonId[0] = subjects.get(position).id;
            tilMon.setError(null);
        });

        if (editing != null) {
            edtTen.setText(editing.ten);
            edtTrinhDo.setText(editing.trinhDo == null ? "" : editing.trinhDo);
            edtMoTa.setText(editing.moTa == null ? "" : editing.moTa);
            edtSoBuoi.setText(String.valueOf(editing.soBuoi));
            edtHocPhi.setText(editing.hocPhi);
            selectedMonId[0] = editing.monId;
            for (MonHoc m : subjects) {
                if (m.id == editing.monId) {
                    actMon.setText(m.ten, false);
                    break;
                }
            }
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(editing == null ? "Thêm khóa học" : "Sửa khóa học")
                .setView(view)
                .setPositiveButton("Lưu", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    tilTen.setError(null);
                    tilMon.setError(null);
                    tilMoTa.setError(null);
                    tilSoBuoi.setError(null);
                    tilHocPhi.setError(null);

                    String ten = text(edtTen);
                    String soBuoiText = text(edtSoBuoi);
                    String hocPhiText = text(edtHocPhi);
                    String moTa = text(edtMoTa);
                    boolean valid = true;
                    if (TextUtils.isEmpty(ten)) {
                        tilTen.setError("Nhập tên khóa học");
                        valid = false;
                    }
                    if (TextUtils.isEmpty(actMon.getText())) {
                        tilMon.setError("Chọn môn học");
                        valid = false;
                    }
                    if (moTa.length() > 500) {
                        tilMoTa.setError("Mô tả tối đa 500 ký tự");
                        valid = false;
                    }
                    int soBuoi = 0;
                    try {
                        soBuoi = Integer.parseInt(soBuoiText);
                        if (soBuoi <= 0) throw new NumberFormatException();
                    } catch (NumberFormatException e) {
                        tilSoBuoi.setError("Số buổi phải là số nguyên > 0");
                        valid = false;
                    }
                    double hocPhi = 0;
                    try {
                        hocPhi = Double.parseDouble(hocPhiText);
                        if (hocPhi < 0) throw new NumberFormatException();
                    } catch (NumberFormatException e) {
                        tilHocPhi.setError("Học phí phải >= 0");
                        valid = false;
                    }
                    if (!valid) return;

                    Map<String, Object> body = new HashMap<>();
                    body.put("mon_id", selectedMonId[0]);
                    body.put("ten", ten);
                    body.put("trinh_do", text(edtTrinhDo));
                    body.put("mo_ta", moTa);
                    body.put("so_buoi", soBuoi);
                    body.put("hoc_phi", hocPhi);

                    if (editing == null) {
                        ApiClient.getService().createCourse(body)
                                .enqueue(saveCallback(dialog, "Đã thêm khóa học"));
                    } else {
                        ApiClient.getService().updateCourse(editing.id, body)
                                .enqueue(saveCallback(dialog, "Đã cập nhật khóa học"));
                    }
                }));
        dialog.show();
    }

    private Callback<Object> saveCallback(AlertDialog dialog, String successMessage) {
        return new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                if (response.isSuccessful()) {
                    dialog.dismiss();
                    Toast.makeText(CourseListActivity.this, successMessage, Toast.LENGTH_SHORT).show();
                    Log.d(TAG, successMessage);
                    loadCourses();
                } else {
                    Toast.makeText(CourseListActivity.this, ApiUtils.errorMessage(response),
                            Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                Toast.makeText(CourseListActivity.this, ApiUtils.networkMessage(t),
                        Toast.LENGTH_LONG).show();
            }
        };
    }

    private void confirmDelete(KhoaHoc item) {
        new AlertDialog.Builder(this)
                .setTitle("Xác nhận xóa")
                .setMessage("Xóa khóa học \"" + item.ten + "\"?\nThao tác này không thể hoàn tác.")
                .setPositiveButton("Xóa", (dialog, which) -> ApiClient.getService().deleteCourse(item.id)
                        .enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (response.isSuccessful()) {
                                    Toast.makeText(CourseListActivity.this,
                                            "Đã xóa khóa học " + item.ten, Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa khóa học " + item.id);
                                    loadCourses();
                                } else {
                                    Toast.makeText(CourseListActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                Toast.makeText(CourseListActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        }))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private String text(TextInputEditText editText) {
        return editText.getText() == null ? "" : editText.getText().toString().trim();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session != null && !session.isLoggedIn()) goLogin();
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
