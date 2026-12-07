package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextUtils;
import android.text.TextWatcher;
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
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.TeacherAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.GiaoVien;
import com.saola.quanly.model.LichDay;
import com.saola.quanly.model.ThuLao;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class TeacherListActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private TeacherAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty;
    private TextInputEditText edtSearch;
    private final List<GiaoVien> allTeachers = new ArrayList<>();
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
        Log.d(TAG, "Mở màn hình quản lý giáo viên");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Quản lý giáo viên");
        toolbar.setNavigationOnClickListener(v -> finish());
        ((TextView) findViewById(R.id.tvSubtitle))
                .setText("Chạm để xem lịch dạy & thù lao • Giữ lâu để xóa");

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setVisibility(admin ? View.VISIBLE : View.GONE);
        fabAdd.setText("Thêm giáo viên");

        TextInputLayout tilSearch = findViewById(R.id.tilSearch);
        tilSearch.setVisibility(View.VISIBLE);
        edtSearch = findViewById(R.id.edtSearch);
        edtSearch.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable s) {
                applyFilter(s == null ? "" : s.toString());
            }
        });

        adapter = new TeacherAdapter(new TeacherAdapter.Listener() {
            @Override
            public void onClick(GiaoVien item) {
                showTeacherInfo(item);
            }

            @Override
            public void onLongClick(GiaoVien item) {
                if (admin) confirmDelete(item);
                else Toast.makeText(TeacherListActivity.this,
                        "Chỉ ADMIN được xóa giáo viên", Toast.LENGTH_SHORT).show();
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::loadTeachers);
        fabAdd.setOnClickListener(v -> showTeacherDialog(null));
        loadTeachers();
    }

    private void loadTeachers() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getTeachers().enqueue(new Callback<List<GiaoVien>>() {
            @Override
            public void onResponse(Call<List<GiaoVien>> call, Response<List<GiaoVien>> response) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    allTeachers.clear();
                    allTeachers.addAll(response.body());
                    applyFilter(text(edtSearch));
                    Log.d(TAG, "Tải " + response.body().size() + " giáo viên");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<GiaoVien>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void applyFilter(String query) {
        String keyword = query == null ? "" : query.trim().toLowerCase(Locale.US);
        List<GiaoVien> filtered = new ArrayList<>();
        for (GiaoVien item : allTeachers) {
            if (keyword.isEmpty()
                    || contains(item.hoTen, keyword)
                    || contains(item.tenDangNhap, keyword)
                    || contains(item.chuyenMon, keyword)
                    || contains(item.email, keyword)) {
                filtered.add(item);
            }
        }
        adapter.setData(filtered);
        if (allTeachers.isEmpty()) {
            tvEmpty.setText("Chưa có giáo viên. Bấm Thêm giáo viên để tạo mới.");
        } else {
            tvEmpty.setText("Không tìm thấy giáo viên phù hợp từ khóa");
        }
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private boolean contains(String value, String keyword) {
        return value != null && value.toLowerCase(Locale.US).contains(keyword);
    }

    private void showError(String message) {
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private void showTeacherInfo(GiaoVien item) {
        ApiClient.getService().getTeacherSchedule(item.id).enqueue(new Callback<List<LichDay>>() {
            @Override
            public void onResponse(Call<List<LichDay>> call, Response<List<LichDay>> response) {
                StringBuilder sb = new StringBuilder();
                sb.append("Chuyên môn: ").append(item.chuyenMon == null ? "--" : item.chuyenMon).append("\n");
                sb.append("Tài khoản: ").append(item.tenDangNhap).append("\n");
                sb.append("Thù lao: ").append(FormatUtils.money(item.thuLaoMoiTiet)).append("/tiết\n\n");
                sb.append("LỊCH DẠY:\n");
                if (response.isSuccessful() && response.body() != null && !response.body().isEmpty()) {
                    for (LichDay row : response.body()) {
                        sb.append("• ").append(FormatUtils.dayName(row.thuTrongTuan)).append(" ")
                                .append(FormatUtils.time(row.gioBatDau)).append("-")
                                .append(FormatUtils.time(row.gioKetThuc)).append(" • ")
                                .append(row.maLop).append(" • ").append(row.tenPhong).append("\n");
                    }
                } else {
                    sb.append("• Chưa có lớp hoặc lịch dạy\n");
                }
                loadSalary(item, sb.toString());
            }

            @Override
            public void onFailure(Call<List<LichDay>> call, Throwable t) {
                loadSalary(item, "Không tải được lịch dạy: " + ApiUtils.networkMessage(t));
            }
        });
    }

    private void loadSalary(GiaoVien item, String baseMessage) {
        ApiClient.getService().getTeacherSalary(item.id).enqueue(new Callback<ThuLao>() {
            @Override
            public void onResponse(Call<ThuLao> call, Response<ThuLao> response) {
                String message = baseMessage;
                if (response.isSuccessful() && response.body() != null) {
                    ThuLao s = response.body();
                    message += "\nTHÙ LAO DỰ KIẾN:\n"
                            + "• " + s.soBuoi + " buổi • " + s.soTiet + " tiết\n"
                            + "• Tổng: " + FormatUtils.money(s.tongThuLao);
                }
                showInfoDialog(item, message);
            }

            @Override
            public void onFailure(Call<ThuLao> call, Throwable t) {
                showInfoDialog(item, baseMessage + "\n\nKhông tải được thù lao.");
            }
        });
    }

    private void showInfoDialog(GiaoVien item, String message) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this)
                .setTitle(item.hoTen)
                .setMessage(message)
                .setNegativeButton("Đóng", null);
        if (admin) {
            builder.setPositiveButton("Sửa", (dialog, which) -> showTeacherDialog(item));
        }
        builder.show();
    }

    private void showTeacherDialog(GiaoVien editing) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_teacher, null, false);
        TextInputLayout tilHoTen = view.findViewById(R.id.tilHoTen);
        TextInputLayout tilThuLao = view.findViewById(R.id.tilThuLao);
        TextInputLayout tilTaiKhoan = view.findViewById(R.id.tilTaiKhoan);
        TextInputLayout tilMatKhau = view.findViewById(R.id.tilMatKhau);
        TextInputEditText edtHoTen = view.findViewById(R.id.edtHoTen);
        TextInputEditText edtChuyenMon = view.findViewById(R.id.edtChuyenMon);
        TextInputEditText edtThuLao = view.findViewById(R.id.edtThuLao);
        TextInputEditText edtTaiKhoan = view.findViewById(R.id.edtTaiKhoan);
        TextInputEditText edtMatKhau = view.findViewById(R.id.edtMatKhau);
        TextInputEditText edtEmail = view.findViewById(R.id.edtEmail);

        if (editing != null) {
            edtHoTen.setText(editing.hoTen);
            edtChuyenMon.setText(editing.chuyenMon);
            edtThuLao.setText(editing.thuLaoMoiTiet);
            edtTaiKhoan.setText(editing.tenDangNhap);
            edtEmail.setText(editing.email);
            tilTaiKhoan.setVisibility(View.GONE);
            tilMatKhau.setVisibility(View.GONE);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(editing == null ? "Thêm giáo viên" : "Sửa giáo viên")
                .setView(view)
                .setPositiveButton("Lưu", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    tilHoTen.setError(null);
                    tilThuLao.setError(null);
                    tilTaiKhoan.setError(null);

                    String hoTen = text(edtHoTen);
                    String taiKhoan = text(edtTaiKhoan);
                    String thuLaoText = text(edtThuLao);
                    boolean valid = true;
                    if (TextUtils.isEmpty(hoTen)) {
                        tilHoTen.setError("Nhập họ tên giáo viên");
                        valid = false;
                    }
                    double thuLao = 0;
                    try {
                        thuLao = Double.parseDouble(thuLaoText);
                        if (thuLao < 0) throw new NumberFormatException();
                    } catch (NumberFormatException e) {
                        tilThuLao.setError("Thù lao phải >= 0");
                        valid = false;
                    }
                    if (editing == null && TextUtils.isEmpty(taiKhoan)) {
                        tilTaiKhoan.setError("Nhập tên đăng nhập");
                        valid = false;
                    }
                    if (!valid) return;

                    Map<String, Object> body = new HashMap<>();
                    body.put("ho_ten", hoTen);
                    body.put("chuyen_mon", text(edtChuyenMon));
                    body.put("thu_lao_moi_tiet", thuLao);
                    body.put("email", text(edtEmail));

                    if (editing == null) {
                        body.put("ten_dang_nhap", taiKhoan);
                        if (!TextUtils.isEmpty(text(edtMatKhau))) {
                            body.put("mat_khau", text(edtMatKhau));
                        }
                        ApiClient.getService().createTeacher(body)
                                .enqueue(saveCallback(dialog, "Đã thêm giáo viên"));
                    } else {
                        ApiClient.getService().updateTeacher(editing.id, body)
                                .enqueue(saveCallback(dialog, "Đã cập nhật giáo viên"));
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
                    Toast.makeText(TeacherListActivity.this, successMessage, Toast.LENGTH_SHORT).show();
                    Log.d(TAG, successMessage);
                    loadTeachers();
                } else {
                    Toast.makeText(TeacherListActivity.this, ApiUtils.errorMessage(response),
                            Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                Toast.makeText(TeacherListActivity.this, ApiUtils.networkMessage(t),
                        Toast.LENGTH_LONG).show();
            }
        };
    }

    private void confirmDelete(GiaoVien item) {
        new AlertDialog.Builder(this)
                .setTitle("Xác nhận xóa")
                .setMessage("Xóa giáo viên \"" + item.hoTen + "\"?")
                .setPositiveButton("Xóa", (dialog, which) -> ApiClient.getService().deleteTeacher(item.id)
                        .enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (response.isSuccessful()) {
                                    Toast.makeText(TeacherListActivity.this,
                                            "Đã xóa giáo viên " + item.hoTen, Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa giáo viên " + item.id);
                                    loadTeachers();
                                } else {
                                    Toast.makeText(TeacherListActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                Toast.makeText(TeacherListActivity.this,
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
