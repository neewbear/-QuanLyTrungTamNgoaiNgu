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
import android.widget.LinearLayout;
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
import com.saola.quanly.adapter.TeacherAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.DonGiaThuLao;
import com.saola.quanly.model.GiaoVien;
import com.saola.quanly.model.LichDay;
import com.saola.quanly.model.MonHoc;
import com.saola.quanly.model.ThuLao;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class TeacherListActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    private static final String[] TRINH_DO_OPTIONS = {"Cử nhân", "Thạc sĩ"};

    private SessionManager session;
    private TeacherAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty;
    private TextInputEditText edtSearch;
    private final List<GiaoVien> allTeachers = new ArrayList<>();
    private final List<MonHoc> subjects = new ArrayList<>();
    private boolean admin;

    private interface MonPicker {
        void onPick(int monId);
    }

    private static class RateRow {
        final DonGiaThuLao rate;
        final TextInputEditText edtGia;

        RateRow(DonGiaThuLao rate, TextInputEditText edtGia) {
            this.rate = rate;
            this.edtGia = edtGia;
        }
    }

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
        toolbar.inflateMenu(R.menu.menu_teacher);
        toolbar.setOnMenuItemClickListener(item -> {
            if (item.getItemId() == R.id.action_salary_rates) {
                openSalaryRatesDialog();
                return true;
            }
            return false;
        });
        ((TextView) findViewById(R.id.tvSubtitle))
                .setText("Chạm để xem hồ sơ, lịch dạy & thù lao • Menu ⋮: đơn giá thù lao");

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
        loadSubjects();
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

    private void loadSubjects() {
        ApiClient.getService().getSubjects().enqueue(new Callback<List<MonHoc>>() {
            @Override
            public void onResponse(Call<List<MonHoc>> call, Response<List<MonHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    subjects.clear();
                    subjects.addAll(response.body());
                }
            }

            @Override
            public void onFailure(Call<List<MonHoc>> call, Throwable t) {
                Log.e(TAG, "Không tải được môn học", t);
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
                    || contains(item.trinhDo, keyword)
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

    private String valueOrDash(String value) {
        return TextUtils.isEmpty(value) ? "--" : value;
    }

    private void showTeacherInfo(GiaoVien item) {
        ApiClient.getService().getTeacherSchedule(item.id).enqueue(new Callback<List<LichDay>>() {
            @Override
            public void onResponse(Call<List<LichDay>> call, Response<List<LichDay>> response) {
                StringBuilder sb = new StringBuilder();
                sb.append("Chuyên môn: ").append(valueOrDash(item.chuyenMon)).append("\n");
                sb.append("Trình độ: ").append(valueOrDash(item.trinhDo)).append("\n");
                sb.append("Bằng cấp: ").append(valueOrDash(item.bangCap)).append("\n");
                sb.append("Lịch làm việc: ").append(valueOrDash(item.lichLamViec)).append("\n");
                sb.append("Hợp đồng: ").append(valueOrDash(item.hopDong)).append("\n");
                sb.append("CV: ").append(valueOrDash(item.cvUrl)).append("\n");
                sb.append("Tài khoản: ").append(item.tenDangNhap).append("\n");
                sb.append("Thù lao cơ bản: ").append(FormatUtils.money(item.thuLaoMoiTiet)).append("/tiết\n\n");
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
                if (response.isSuccessful() && response.body() != null && response.body().giaoVienId > 0) {
                    ThuLao s = response.body();
                    message += "\nTHÙ LAO DỰ KIẾN (đơn giá môn × trình độ × hệ số khóa):\n"
                            + "• " + s.soBuoi + " buổi • " + s.soTiet + " tiết\n"
                            + "• Tổng: " + FormatUtils.money(s.tongThuLao) + "\n";
                    if (s.chiTietLop != null && !s.chiTietLop.isEmpty()) {
                        message += "• Theo lớp:\n";
                        for (ThuLao.ChiTietLop c : s.chiTietLop) {
                            message += "  - " + c.maLop + " • " + c.tenKhoaHoc
                                    + "\n    " + c.soBuoi + " buổi • " + c.soTiet + " tiết • "
                                    + FormatUtils.money(c.donGiaMoiTiet) + "/tiết × "
                                    + valueOrDash(c.heSoKho) + " = " + FormatUtils.money(c.tongThuLao) + "\n";
                        }
                    }
                    if (s.donGiaTheoTrinhDo != null && !s.donGiaTheoTrinhDo.isEmpty()) {
                        message += "• Đơn giá theo trình độ:\n";
                        for (ThuLao.DonGiaTheoTrinhDo d : s.donGiaTheoTrinhDo) {
                            message += "  - " + d.tenMon + " (" + d.trinhDo + "): "
                                    + FormatUtils.money(d.donGiaMoiTiet) + "/tiết\n";
                        }
                    }
                } else {
                    message += "\n\nTHÙ LAO DỰ KIẾN: chưa có dữ liệu";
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
        AlertDialog dialog = builder.show();
        // Làm link CV trong nội dung có thể bấm để mở.
        if (dialog.findViewById(android.R.id.message) instanceof TextView) {
            TextView tvMessage = dialog.findViewById(android.R.id.message);
            android.text.util.Linkify.addLinks(tvMessage, android.text.util.Linkify.WEB_URLS);
            tvMessage.setMovementMethod(android.text.method.LinkMovementMethod.getInstance());
        }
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
        MaterialAutoCompleteTextView actTrinhDo = view.findViewById(R.id.actTrinhDo);
        TextInputEditText edtBangCap = view.findViewById(R.id.edtBangCap);
        TextInputEditText edtCvUrl = view.findViewById(R.id.edtCvUrl);
        TextInputEditText edtLichLamViec = view.findViewById(R.id.edtLichLamViec);
        TextInputEditText edtHopDong = view.findViewById(R.id.edtHopDong);

        actTrinhDo.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, TRINH_DO_OPTIONS));

        if (editing != null) {
            edtHoTen.setText(editing.hoTen);
            edtChuyenMon.setText(editing.chuyenMon);
            edtThuLao.setText(FormatUtils.plainMoney(editing.thuLaoMoiTiet));
            edtTaiKhoan.setText(editing.tenDangNhap);
            edtEmail.setText(editing.email);
            if (!TextUtils.isEmpty(editing.trinhDo)) {
                actTrinhDo.setText(editing.trinhDo, false);
            }
            edtBangCap.setText(editing.bangCap);
            edtCvUrl.setText(editing.cvUrl);
            edtLichLamViec.setText(editing.lichLamViec);
            edtHopDong.setText(editing.hopDong);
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
                        thuLao = Double.parseDouble(thuLaoText.replace(',', '.'));
                        if (!Double.isFinite(thuLao) || thuLao < 0) throw new NumberFormatException();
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
                    body.put("trinh_do", text(actTrinhDo));
                    body.put("bang_cap", text(edtBangCap));
                    body.put("cv_url", text(edtCvUrl));
                    body.put("lich_lam_viec", text(edtLichLamViec));
                    body.put("hop_dong", text(edtHopDong));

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

    // ===== Đơn giá thù lao theo môn học + trình độ =====

    private void bindRateSubjects(MaterialAutoCompleteTextView actMon, MonPicker picker) {
        List<String> names = new ArrayList<>();
        for (MonHoc m : subjects) names.add(m.ten);
        actMon.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_dropdown_item_1line, names));
        actMon.setOnItemClickListener((parent, v, position, id) -> {
            if (position >= 0 && position < subjects.size()) {
                picker.onPick(subjects.get(position).id);
            }
        });
    }

    private void populateRateSubjects(MaterialAutoCompleteTextView actMon, MonPicker picker) {
        if (!subjects.isEmpty()) {
            bindRateSubjects(actMon, picker);
            return;
        }
        ApiClient.getService().getSubjects().enqueue(new Callback<List<MonHoc>>() {
            @Override
            public void onResponse(Call<List<MonHoc>> call, Response<List<MonHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    subjects.clear();
                    subjects.addAll(response.body());
                    bindRateSubjects(actMon, picker);
                }
            }

            @Override
            public void onFailure(Call<List<MonHoc>> call, Throwable t) {
                Log.e(TAG, "Không tải được môn học cho đơn giá", t);
            }
        });
    }

    private void openSalaryRatesDialog() {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_salary_rates, null, false);
        LinearLayout layoutRates = view.findViewById(R.id.layoutRates);
        TextView tvEmptyRates = view.findViewById(R.id.tvEmptyRates);
        TextView tvRateError = view.findViewById(R.id.tvRateError);
        MaterialAutoCompleteTextView actNewMon = view.findViewById(R.id.actNewMon);
        MaterialAutoCompleteTextView actNewTrinhDo = view.findViewById(R.id.actNewTrinhDo);
        TextInputLayout tilNewMon = view.findViewById(R.id.tilNewMon);
        TextInputLayout tilNewTrinhDo = view.findViewById(R.id.tilNewTrinhDo);
        TextInputLayout tilNewGia = view.findViewById(R.id.tilNewGia);
        TextInputEditText edtNewGia = view.findViewById(R.id.edtNewGia);
        TextInputEditText edtNewGhiChu = view.findViewById(R.id.edtNewGhiChu);
        View sectionAddRate = view.findViewById(R.id.sectionAddRate);
        TextView tvSalaryHint = view.findViewById(R.id.tvSalaryHint);

        sectionAddRate.setVisibility(admin ? View.VISIBLE : View.GONE);
        if (!admin) {
            tvSalaryHint.setText("Đơn giá mỗi tiết (45 phút) theo môn học và trình độ giáo viên. Chỉ ADMIN được sửa đơn giá.");
        }

        final List<RateRow> rows = new ArrayList<>();
        final Integer[] newMonId = {null};

        actNewTrinhDo.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, TRINH_DO_OPTIONS));
        actNewTrinhDo.setOnItemClickListener((parent, v, position, id) -> tilNewTrinhDo.setError(null));
        populateRateSubjects(actNewMon, monId -> {
            newMonId[0] = monId;
            tilNewMon.setError(null);
        });

        AlertDialog.Builder builder = new AlertDialog.Builder(this)
                .setTitle("Đơn giá thù lao")
                .setView(view)
                .setNegativeButton("Đóng", null);
        if (admin) builder.setPositiveButton("Lưu đơn giá", null);
        AlertDialog dialog = builder.create();

        dialog.setOnShowListener(d -> {
            refreshSalaryRates(dialog, layoutRates, tvEmptyRates, rows, tvRateError);
            if (admin) {
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> saveSalaryRates(
                        dialog, rows, tvRateError, newMonId[0], actNewMon, actNewTrinhDo,
                        edtNewGia, edtNewGhiChu, tilNewMon, tilNewTrinhDo, tilNewGia));
            }
        });
        dialog.show();
    }

    private void refreshSalaryRates(AlertDialog dialog, LinearLayout container, TextView tvEmptyRates,
                                    List<RateRow> rows, TextView tvRateError) {
        tvRateError.setVisibility(View.GONE);
        container.removeAllViews();
        rows.clear();
        ApiClient.getService().getSalaryRates().enqueue(new Callback<List<DonGiaThuLao>>() {
            @Override
            public void onResponse(Call<List<DonGiaThuLao>> call, Response<List<DonGiaThuLao>> response) {
                if (!dialog.isShowing() || isFinishing() || isDestroyed()) return;
                if (response.isSuccessful() && response.body() != null) {
                    List<DonGiaThuLao> list = response.body();
                    tvEmptyRates.setText("Chưa có đơn giá thù lao nào.");
                    tvEmptyRates.setVisibility(list.isEmpty() ? View.VISIBLE : View.GONE);
                    LayoutInflater inflater = LayoutInflater.from(TeacherListActivity.this);
                    for (DonGiaThuLao rate : list) {
                        View rowView = inflater.inflate(R.layout.item_salary_rate, container, false);
                        TextView label = rowView.findViewById(R.id.tvRateLabel);
                        TextView note = rowView.findViewById(R.id.tvRateNote);
                        TextInputEditText edtGia = rowView.findViewById(R.id.edtRateGia);
                        View btnDelete = rowView.findViewById(R.id.btnDeleteRate);
                        label.setText(rate.label());
                        note.setText(TextUtils.isEmpty(rate.ghiChu)
                                ? "Đơn giá mỗi tiết (45 phút)" : rate.ghiChu);
                        edtGia.setText(FormatUtils.plainMoney(rate.donGiaMoiTiet));
                        edtGia.setEnabled(admin);
                        edtGia.setFocusable(admin);
                        btnDelete.setVisibility(admin ? View.VISIBLE : View.GONE);
                        btnDelete.setOnClickListener(v -> confirmDeleteSalaryRate(
                                dialog, rate, container, tvEmptyRates, rows, tvRateError));
                        container.addView(rowView);
                        rows.add(new RateRow(rate, edtGia));
                    }
                } else if (response.code() == 401) {
                    session.logout();
                    dialog.dismiss();
                    goLogin();
                } else {
                    tvEmptyRates.setText("Không tải được đơn giá: " + ApiUtils.errorMessage(response));
                    tvEmptyRates.setVisibility(View.VISIBLE);
                }
            }

            @Override
            public void onFailure(Call<List<DonGiaThuLao>> call, Throwable t) {
                if (!dialog.isShowing() || isFinishing() || isDestroyed()) return;
                tvEmptyRates.setText("Không tải được đơn giá: " + ApiUtils.networkMessage(t));
                tvEmptyRates.setVisibility(View.VISIBLE);
            }
        });
    }

    private void confirmDeleteSalaryRate(AlertDialog dialog, DonGiaThuLao rate, LinearLayout container,
                                         TextView tvEmptyRates, List<RateRow> rows, TextView tvRateError) {
        new AlertDialog.Builder(this)
                .setTitle("Xóa đơn giá")
                .setMessage("Xóa đơn giá \"" + rate.label() + "\"?")
                .setPositiveButton("Xóa", (d, which) -> ApiClient.getService().deleteSalaryRate(rate.id)
                        .enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (response.isSuccessful()) {
                                    Toast.makeText(TeacherListActivity.this,
                                            "Đã xóa đơn giá " + rate.label(), Toast.LENGTH_SHORT).show();
                                    refreshSalaryRates(dialog, container, tvEmptyRates, rows, tvRateError);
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

    private Double parseSalaryPrice(String raw) {
        if (raw == null) return null;
        String s = raw.trim();
        if (s.isEmpty()) return null;
        if (!s.matches("[0-9.,\\s]+")) return null;
        double value = FormatUtils.parseMoney(s);
        if (!Double.isFinite(value) || value < 0) return null;
        return value;
    }

    private void showRateError(TextView tvRateError, String message) {
        tvRateError.setText(message);
        tvRateError.setVisibility(View.VISIBLE);
    }

    private void saveSalaryRates(AlertDialog dialog, List<RateRow> rows, TextView tvRateError,
                                 Integer newMonId, MaterialAutoCompleteTextView actNewMon,
                                 MaterialAutoCompleteTextView actNewTrinhDo, TextInputEditText edtNewGia,
                                 TextInputEditText edtNewGhiChu, TextInputLayout tilNewMon,
                                 TextInputLayout tilNewTrinhDo, TextInputLayout tilNewGia) {
        tvRateError.setVisibility(View.GONE);
        tilNewMon.setError(null);
        tilNewTrinhDo.setError(null);
        tilNewGia.setError(null);

        List<Map<String, Object>> items = new ArrayList<>();
        for (RateRow row : rows) {
            Double price = parseSalaryPrice(text(row.edtGia));
            if (price == null) {
                showRateError(tvRateError, "Đơn giá của " + row.rate.label() + " không hợp lệ (số không âm).");
                return;
            }
            Map<String, Object> item = new HashMap<>();
            item.put("mon_id", row.rate.monId);
            item.put("trinh_do", row.rate.trinhDo);
            item.put("don_gia_moi_tiet", price);
            item.put("ghi_chu", row.rate.ghiChu);
            items.add(item);
        }

        String newMonText = actNewMon.getText() == null ? "" : actNewMon.getText().toString().trim();
        String newTrinhDo = actNewTrinhDo.getText() == null ? "" : actNewTrinhDo.getText().toString().trim();
        String newGiaText = text(edtNewGia);
        String newGhiChu = text(edtNewGhiChu);
        boolean hasNew = !TextUtils.isEmpty(newMonText) || !TextUtils.isEmpty(newTrinhDo)
                || !TextUtils.isEmpty(newGiaText) || !TextUtils.isEmpty(newGhiChu);
        if (hasNew) {
            boolean valid = true;
            if (newMonId == null) {
                tilNewMon.setError("Chọn môn học");
                valid = false;
            }
            if (TextUtils.isEmpty(newTrinhDo)) {
                tilNewTrinhDo.setError("Chọn trình độ");
                valid = false;
            }
            Double price = parseSalaryPrice(newGiaText);
            if (price == null) {
                tilNewGia.setError("Đơn giá phải là số không âm");
                valid = false;
            }
            if (!valid) return;
            Map<String, Object> item = new HashMap<>();
            item.put("mon_id", newMonId);
            item.put("trinh_do", newTrinhDo);
            item.put("don_gia_moi_tiet", price);
            item.put("ghi_chu", TextUtils.isEmpty(newGhiChu) ? null : newGhiChu);
            items.add(item);
        }

        if (items.isEmpty()) {
            showRateError(tvRateError, "Chưa có đơn giá nào để lưu.");
            return;
        }

        final int total = items.size();
        ApiClient.getService().updateSalaryRates(Collections.singletonMap("items", items))
                .enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(Call<Object> call, Response<Object> response) {
                        if (response.isSuccessful()) {
                            Toast.makeText(TeacherListActivity.this,
                                    "Đã lưu " + total + " đơn giá thù lao", Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Lưu " + total + " đơn giá thù lao");
                            dialog.dismiss();
                        } else if (response.code() == 401) {
                            session.logout();
                            dialog.dismiss();
                            goLogin();
                        } else {
                            showRateError(tvRateError, ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<Object> call, Throwable t) {
                        showRateError(tvRateError, ApiUtils.networkMessage(t));
                    }
                });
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

    private String text(MaterialAutoCompleteTextView editText) {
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
