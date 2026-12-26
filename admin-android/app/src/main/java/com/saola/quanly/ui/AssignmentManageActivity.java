package com.saola.quanly.ui;

import android.content.Context;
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
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.chip.Chip;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.ContentAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.Assignment;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.ClassOptions;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

/**
 * Quản lý bài tập của lớp (ADMIN: mọi lớp; GIÁO VIÊN: lớp mình dạy):
 * xem, tạo, sửa, xóa bài tập; chạm vào bài tập để mở màn chấm bài.
 */
public class AssignmentManageActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    private static final String[] TYPE_CODES = {"BAI_TAP", "BAI_KIEM_TRA", "TEST_ONLINE"};
    private static final String[] TYPE_LABELS = {"Bài tập", "Bài kiểm tra", "Test online"};
    private static final String[] STATUS_CODES = {"DangMo", "DaDong"};
    private static final String[] STATUS_LABELS = {"Đang mở", "Đã đóng"};

    private SessionManager session;
    private ContentAdapter<Assignment> adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private TextInputEditText edtSearch;
    private Chip chipFilterClass;
    private final List<Assignment> allItems = new ArrayList<>();
    private final List<LopHoc> classes = new ArrayList<>();
    private int filterLopId = 0;
    private boolean firstResume = true;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        User user = session.getUser();
        if (!ClassOptions.canManageContent(user)) {
            Toast.makeText(this, "Tài khoản không có quyền quản lý bài tập", Toast.LENGTH_LONG).show();
            finish();
            return;
        }
        boolean admin = ClassOptions.isAdmin(user);

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình quản lý bài tập");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Bài tập & chấm bài");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText(admin
                ? "Chạm để chấm bài • Giữ để sửa / xóa"
                : "Chạm để chấm bài • Giữ để sửa / xóa bài tập lớp mình dạy");

        chipFilterClass = findViewById(R.id.chipFilterClass);
        chipFilterClass.setVisibility(View.VISIBLE);
        chipFilterClass.setOnClickListener(v -> ClassOptions.showFilterDialog(this, classes,
                filterLopId, lopId -> {
                    filterLopId = lopId;
                    updateFilterChip();
                    loadAssignments();
                }));

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setText("Thêm bài tập");
        fabAdd.setOnClickListener(v -> openForm(null));

        TextInputLayout tilSearch = findViewById(R.id.tilSearch);
        tilSearch.setVisibility(View.VISIBLE);
        tilSearch.setHint("Tìm theo tiêu đề, mô tả, mã lớp");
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

        adapter = new ContentAdapter<>(this::bindItem, new ContentAdapter.Listener<Assignment>() {
            @Override
            public void onClick(Assignment item) {
                openGrading(item);
            }

            @Override
            public void onLongClick(Assignment item) {
                showOptions(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::reloadAll);

        loadClasses();
        loadAssignments();
    }

    private void reloadAll() {
        loadClasses();
        loadAssignments();
    }

    private void loadClasses() {
        ClassOptions.load(session, new ClassOptions.Listener() {
            @Override
            public void onLoaded(List<LopHoc> data) {
                if (isFinishing() || isDestroyed()) return;
                classes.clear();
                classes.addAll(data);
                updateFilterChip();
            }

            @Override
            public void onError(String message, int code) {
                if (code == 401) {
                    session.logout();
                    goLogin();
                }
            }
        });
    }

    private void updateFilterChip() {
        if (chipFilterClass == null) return;
        LopHoc selected = ClassOptions.find(classes, filterLopId);
        chipFilterClass.setText(filterLopId > 0 && selected != null
                ? "Lọc lớp: " + selected.maLop : "Lọc lớp: Tất cả");
    }

    private void loadAssignments() {
        if (progressBar == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getAdminAssignments(filterLopId > 0 ? filterLopId : null)
                .enqueue(new Callback<List<Assignment>>() {
                    @Override
                    public void onResponse(Call<List<Assignment>> call,
                                           Response<List<Assignment>> response) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        if (response.isSuccessful() && response.body() != null) {
                            allItems.clear();
                            allItems.addAll(response.body());
                            applyFilter(text(edtSearch));
                            tvSubtitle.setText(allItems.size() + " bài tập"
                                    + (filterLopId > 0 ? " • Đang lọc theo lớp" : "")
                                    + " • Chạm để chấm bài • Giữ để sửa / xóa");
                            Log.d(TAG, "Tải " + allItems.size() + " bài tập");
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<Assignment>> call, Throwable t) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void applyFilter(String query) {
        String keyword = query == null ? "" : query.trim().toLowerCase(Locale.US);
        List<Assignment> filtered = new ArrayList<>();
        for (Assignment item : allItems) {
            if (keyword.isEmpty()
                    || contains(item.tieuDe, keyword)
                    || contains(item.moTa, keyword)
                    || contains(item.maLop, keyword)
                    || contains(item.tenKhoaHoc, keyword)
                    || contains(typeLabel(item.loai), keyword)) {
                filtered.add(item);
            }
        }
        adapter.setData(filtered);
        tvEmpty.setText(allItems.isEmpty()
                ? "Chưa có bài tập nào. Bấm Thêm bài tập để tạo mới."
                : "Không tìm thấy bài tập phù hợp");
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void bindItem(ContentAdapter.VH holder, Assignment item) {
        Context ctx = holder.itemView.getContext();
        holder.tvTitle.setText(TextUtils.isEmpty(item.tieuDe) ? "--" : item.tieuDe);
        if ("DaDong".equals(item.trangThai)) {
            holder.tvBadge.setText("Đã đóng");
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_purple);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.stat_purple_text));
        } else if (item.quaHan) {
            holder.tvBadge.setText("Quá hạn");
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_amber);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.warning));
        } else {
            holder.tvBadge.setText("Đang mở");
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_green);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.success));
        }
        holder.tvSubtitle.setText(item.maLop + " • "
                + (TextUtils.isEmpty(item.tenKhoaHoc) ? "--" : item.tenKhoaHoc)
                + " • " + typeLabel(item.loai));
        String maxScore = FormatUtils.heSo(FormatUtils.parseDouble(item.diemToiDa));
        holder.tvMeta.setText("Hạn nộp: "
                + (TextUtils.isEmpty(item.hanNop) ? "Không giới hạn" : FormatUtils.dateTime(item.hanNop))
                + " • Tối đa " + maxScore + " điểm\n"
                + item.soBaiNop + "/" + item.soHocVien + " học viên đã nộp • "
                + item.soDaCham + " đã chấm");
        if (TextUtils.isEmpty(item.moTa)) {
            holder.tvBody.setVisibility(View.GONE);
        } else {
            holder.tvBody.setText(item.moTa);
            holder.tvBody.setVisibility(View.VISIBLE);
        }
    }

    private void openGrading(Assignment item) {
        Intent intent = new Intent(this, AssignmentGradingActivity.class);
        intent.putExtra(AssignmentGradingActivity.EXTRA_BAI_TAP_ID, item.id);
        startActivity(intent);
    }

    private void showOptions(Assignment item) {
        String message = "Lớp " + item.maLop + " • " + typeLabel(item.loai)
                + " • Tối đa " + FormatUtils.heSo(FormatUtils.parseDouble(item.diemToiDa)) + " điểm\n"
                + item.soBaiNop + "/" + item.soHocVien + " học viên đã nộp • "
                + item.soDaCham + " đã chấm\n"
                + "Hạn nộp: "
                + (TextUtils.isEmpty(item.hanNop) ? "Không giới hạn" : FormatUtils.dateTime(item.hanNop))
                + (item.soBaiNop > 0 ? "\n\nBài tập đã có bài nộp: không thể xóa hoặc chuyển lớp." : "");
        new AlertDialog.Builder(this)
                .setTitle(item.tieuDe == null ? "Bài tập" : item.tieuDe)
                .setMessage(message)
                .setPositiveButton("Sửa", (d, which) -> openForm(item))
                .setNeutralButton("Xóa", (d, which) -> confirmDelete(item))
                .setNegativeButton("Đóng", null)
                .show();
    }

    private void confirmDelete(Assignment item) {
        new AlertDialog.Builder(this)
                .setTitle("Xóa bài tập")
                .setMessage("Xóa bài tập \"" + item.tieuDe + "\" của lớp " + item.maLop + "?\n"
                        + "Học viên sẽ không còn thấy bài tập này trên ứng dụng.")
                .setPositiveButton("Xóa", (dialog, which) ->
                        ApiClient.getService().deleteAssignment(item.id).enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (isFinishing() || isDestroyed()) return;
                                if (response.isSuccessful()) {
                                    Toast.makeText(AssignmentManageActivity.this,
                                            "Đã xóa bài tập", Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa bài tập #" + item.id);
                                    loadAssignments();
                                } else if (response.code() == 401) {
                                    session.logout();
                                    goLogin();
                                } else {
                                    Toast.makeText(AssignmentManageActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                    loadAssignments();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                if (isFinishing() || isDestroyed()) return;
                                Toast.makeText(AssignmentManageActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        }))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void openForm(Assignment editing) {
        final List<LopHoc> active = ClassOptions.activeOnly(classes);
        if (editing == null && active.isEmpty()) {
            Toast.makeText(this, "Chưa có lớp học khả dụng để tạo bài tập", Toast.LENGTH_LONG).show();
            loadClasses();
            return;
        }
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_assignment, null, false);
        TextInputLayout tilLop = view.findViewById(R.id.tilLop);
        MaterialAutoCompleteTextView actLop = view.findViewById(R.id.actLop);
        TextInputLayout tilTieuDe = view.findViewById(R.id.tilTieuDe);
        TextInputEditText edtTieuDe = view.findViewById(R.id.edtTieuDe);
        MaterialAutoCompleteTextView actLoai = view.findViewById(R.id.actLoai);
        MaterialAutoCompleteTextView actTrangThai = view.findViewById(R.id.actTrangThai);
        TextInputEditText edtHanNop = view.findViewById(R.id.edtHanNop);
        TextInputLayout tilDiemToiDa = view.findViewById(R.id.tilDiemToiDa);
        TextInputEditText edtDiemToiDa = view.findViewById(R.id.edtDiemToiDa);
        TextInputLayout tilMoTa = view.findViewById(R.id.tilMoTa);
        TextInputEditText edtMoTa = view.findViewById(R.id.edtMoTa);
        TextView tvError = view.findViewById(R.id.tvError);

        actLoai.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, TYPE_LABELS));
        final String[] selectedLoai = {TYPE_CODES[0]};
        actLoai.setText(TYPE_LABELS[0], false);
        actLoai.setOnClickListener(v -> actLoai.showDropDown());
        actLoai.setOnItemClickListener((parent, v, position, id) -> {
            if (position >= 0 && position < TYPE_CODES.length) {
                selectedLoai[0] = TYPE_CODES[position];
                actLoai.setText(TYPE_LABELS[position], false);
            }
        });

        actTrangThai.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, STATUS_LABELS));
        final String[] selectedTrangThai = {STATUS_CODES[0]};
        actTrangThai.setText(STATUS_LABELS[0], false);
        actTrangThai.setOnClickListener(v -> actTrangThai.showDropDown());
        actTrangThai.setOnItemClickListener((parent, v, position, id) -> {
            if (position >= 0 && position < STATUS_CODES.length) {
                selectedTrangThai[0] = STATUS_CODES[position];
                actTrangThai.setText(STATUS_LABELS[position], false);
            }
        });

        final Integer[] selectedLopId = {null};
        if (editing == null) {
            List<String> labels = new ArrayList<>();
            for (LopHoc lop : active) labels.add(ClassOptions.label(lop));
            actLop.setAdapter(new ArrayAdapter<>(this,
                    android.R.layout.simple_dropdown_item_1line, labels));
            int defaultIndex = 0;
            if (filterLopId > 0) {
                for (int i = 0; i < active.size(); i++) {
                    if (active.get(i).id == filterLopId) {
                        defaultIndex = i;
                        break;
                    }
                }
            }
            selectedLopId[0] = active.get(defaultIndex).id;
            actLop.setText(labels.get(defaultIndex), false);
            actLop.setOnClickListener(v -> actLop.showDropDown());
            actLop.setOnItemClickListener((parent, v, position, id) -> {
                if (position >= 0 && position < active.size()) {
                    selectedLopId[0] = active.get(position).id;
                    actLop.setText(labels.get(position), false);
                    tilLop.setError(null);
                }
            });
            edtDiemToiDa.setText("10");
        } else {
            tilLop.setVisibility(View.GONE);
            edtTieuDe.setText(editing.tieuDe);
            int typeIdx = typeIndex(editing.loai);
            selectedLoai[0] = TYPE_CODES[typeIdx];
            actLoai.setText(TYPE_LABELS[typeIdx], false);
            int statusIdx = statusIndex(editing.trangThai);
            selectedTrangThai[0] = STATUS_CODES[statusIdx];
            actTrangThai.setText(STATUS_LABELS[statusIdx], false);
            edtHanNop.setText(deadlineForInput(editing.hanNop));
            edtDiemToiDa.setText(FormatUtils.heSo(FormatUtils.parseDouble(editing.diemToiDa)));
            edtMoTa.setText(editing.moTa);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(editing == null
                        ? "Thêm bài tập"
                        : "Sửa bài tập • " + editing.maLop)
                .setView(view)
                .setPositiveButton("Lưu", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                tilLop.setError(null);
                tilTieuDe.setError(null);
                tilDiemToiDa.setError(null);
                tilMoTa.setError(null);
                tvError.setVisibility(View.GONE);

                String tieuDe = text(edtTieuDe);
                String moTa = text(edtMoTa);
                String hanNopRaw = text(edtHanNop);
                String diemText = text(edtDiemToiDa);
                boolean valid = true;
                if (editing == null && selectedLopId[0] == null) {
                    tilLop.setError("Chọn lớp học");
                    valid = false;
                }
                if (tieuDe.length() < 1 || tieuDe.length() > 200) {
                    tilTieuDe.setError("Tiêu đề bài tập phải từ 1 đến 200 ký tự");
                    valid = false;
                }
                double diemToiDa = 0;
                try {
                    diemToiDa = Double.parseDouble(diemText.replace(',', '.'));
                    if (!Double.isFinite(diemToiDa) || diemToiDa <= 0 || diemToiDa > 10) {
                        throw new NumberFormatException();
                    }
                    diemToiDa = Math.round(diemToiDa * 100) / 100.0;
                } catch (NumberFormatException e) {
                    tilDiemToiDa.setError("Điểm tối đa phải là số trong khoảng (0; 10]");
                    valid = false;
                }
                String hanNop = normalizeDeadline(hanNopRaw);
                if (hanNop == null) {
                    Toast.makeText(AssignmentManageActivity.this,
                            "Hạn nộp phải có dạng yyyy-MM-dd HH:mm (giờ hợp lệ) hoặc để trống",
                            Toast.LENGTH_LONG).show();
                    valid = false;
                }
                if (moTa.length() > 1000) {
                    tilMoTa.setError("Mô tả tối đa 1000 ký tự");
                    valid = false;
                }
                if (!valid) return;

                submitting[0] = true;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                Map<String, Object> body = new HashMap<>();
                if (editing == null) body.put("lop_id", selectedLopId[0]);
                body.put("tieu_de", tieuDe);
                body.put("mo_ta", moTa);
                body.put("loai", selectedLoai[0]);
                body.put("trang_thai", selectedTrangThai[0]);
                body.put("han_nop", hanNop);
                body.put("diem_toi_da", diemToiDa);
                Call<Object> call = editing == null
                        ? ApiClient.getService().createAssignment(body)
                        : ApiClient.getService().updateAssignment(editing.id, body);
                call.enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(Call<Object> call, Response<Object> response) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        if (response.isSuccessful()) {
                            dialog.dismiss();
                            Toast.makeText(AssignmentManageActivity.this,
                                    editing == null ? "Đã tạo bài tập" : "Đã cập nhật bài tập",
                                    Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Lưu bài tập " + tieuDe);
                            loadAssignments();
                        } else if (response.code() == 401) {
                            dialog.dismiss();
                            session.logout();
                            goLogin();
                        } else {
                            showDialogError(tvError, ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<Object> call, Throwable t) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        showDialogError(tvError, ApiUtils.networkMessage(t));
                    }
                });
            });
        });
        dialog.show();
    }

    /** Chuẩn hóa hạn nộp người dùng nhập: '' -> '' (không giới hạn); sai định dạng -> null. */
    private String normalizeDeadline(String raw) {
        if (raw == null) return "";
        String s = raw.trim().replace('T', ' ');
        if (s.isEmpty()) return "";
        if (!s.matches("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}(:\\d{2})?")) return null;
        String pattern = s.length() > 16 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd HH:mm";
        try {
            SimpleDateFormat fmt = new SimpleDateFormat(pattern, Locale.US);
            fmt.setLenient(false);
            Date parsed = fmt.parse(s);
            if (parsed == null) return null;
            return s.length() > 16 ? s : s + ":00";
        } catch (Exception e) {
            return null;
        }
    }

    /** Đưa hạn nộp từ API (ISO) về dạng yyyy-MM-dd HH:mm để hiển thị lại trong ô nhập. */
    private String deadlineForInput(String value) {
        if (value == null) return "";
        String v = value.replace('T', ' ');
        return v.length() >= 16 ? v.substring(0, 16) : v;
    }

    private int typeIndex(String code) {
        for (int i = 0; i < TYPE_CODES.length; i++) {
            if (TYPE_CODES[i].equals(code)) return i;
        }
        return 0;
    }

    private String typeLabel(String code) {
        return TYPE_LABELS[typeIndex(code)];
    }

    private int statusIndex(String code) {
        for (int i = 0; i < STATUS_CODES.length; i++) {
            if (STATUS_CODES[i].equals(code)) return i;
        }
        return 0;
    }

    private void showDialogError(TextView tvError, String message) {
        tvError.setText(message);
        tvError.setVisibility(View.VISIBLE);
    }

    private void showError(String message) {
        tvSubtitle.setText("Lỗi tải dữ liệu");
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private boolean contains(String value, String keyword) {
        return value != null && value.toLowerCase(Locale.US).contains(keyword);
    }

    private String text(TextInputEditText editText) {
        return editText.getText() == null ? "" : editText.getText().toString().trim();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session == null) return;
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        if (firstResume) {
            firstResume = false;
            return;
        }
        // Quay lại từ màn chấm bài: cập nhật số bài nộp / đã chấm.
        loadAssignments();
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
