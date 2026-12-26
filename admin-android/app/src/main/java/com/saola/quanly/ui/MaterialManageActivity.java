package com.saola.quanly.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.text.util.Linkify;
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
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.Material;
import com.saola.quanly.model.User;
import com.saola.quanly.util.ClassOptions;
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

/**
 * Quản lý tài liệu lớp (ADMIN: mọi lớp; GIÁO VIÊN: lớp mình dạy): xem, thêm, sửa, xóa.
 * Tài liệu được học viên của lớp xem trong mục Tài liệu trên ứng dụng Client.
 */
public class MaterialManageActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    private static final String[] TYPE_CODES = {"PDF", "BAI_DOC", "VIDEO", "BAI_TAP", "KHAC"};
    private static final String[] TYPE_LABELS = {"PDF", "Bài đọc", "Video", "Bài tập", "Khác"};

    private SessionManager session;
    private ContentAdapter<Material> adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private TextInputEditText edtSearch;
    private Chip chipFilterClass;
    private final List<Material> allItems = new ArrayList<>();
    private final List<LopHoc> classes = new ArrayList<>();
    private int filterLopId = 0;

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
            Toast.makeText(this, "Tài khoản không có quyền quản lý tài liệu lớp", Toast.LENGTH_LONG).show();
            finish();
            return;
        }
        boolean admin = ClassOptions.isAdmin(user);

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình quản lý tài liệu lớp");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Tài liệu lớp");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText(admin
                ? "Tài liệu học tập của các lớp • Chạm để xem / sửa / xóa"
                : "Tài liệu các lớp bạn dạy • Chạm để xem / sửa / xóa");

        chipFilterClass = findViewById(R.id.chipFilterClass);
        chipFilterClass.setVisibility(View.VISIBLE);
        chipFilterClass.setOnClickListener(v -> ClassOptions.showFilterDialog(this, classes,
                filterLopId, lopId -> {
                    filterLopId = lopId;
                    updateFilterChip();
                    loadMaterials();
                }));

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setText("Thêm tài liệu");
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

        adapter = new ContentAdapter<>(this::bindItem, new ContentAdapter.Listener<Material>() {
            @Override
            public void onClick(Material item) {
                showDetail(item);
            }

            @Override
            public void onLongClick(Material item) {
                confirmDelete(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::reloadAll);

        loadClasses();
        loadMaterials();
    }

    private void reloadAll() {
        loadClasses();
        loadMaterials();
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

    private void loadMaterials() {
        if (progressBar == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getAdminMaterials(filterLopId > 0 ? filterLopId : null)
                .enqueue(new Callback<List<Material>>() {
                    @Override
                    public void onResponse(Call<List<Material>> call, Response<List<Material>> response) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        if (response.isSuccessful() && response.body() != null) {
                            allItems.clear();
                            allItems.addAll(response.body());
                            applyFilter(text(edtSearch));
                            tvSubtitle.setText(allItems.size() + " tài liệu"
                                    + (filterLopId > 0 ? " • Đang lọc theo lớp" : "")
                                    + " • Học viên lớp xem được ngay sau khi đăng");
                            Log.d(TAG, "Tải " + allItems.size() + " tài liệu lớp");
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<Material>> call, Throwable t) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void applyFilter(String query) {
        String keyword = query == null ? "" : query.trim().toLowerCase(Locale.US);
        List<Material> filtered = new ArrayList<>();
        for (Material item : allItems) {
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
                ? "Chưa có tài liệu nào. Bấm Thêm tài liệu để tạo mới."
                : "Không tìm thấy tài liệu phù hợp");
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void bindItem(ContentAdapter.VH holder, Material item) {
        Context ctx = holder.itemView.getContext();
        holder.tvTitle.setText(TextUtils.isEmpty(item.tieuDe) ? "--" : item.tieuDe);
        holder.tvBadge.setText(typeLabel(item.loai));
        if ("VIDEO".equals(item.loai)) {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_purple);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.stat_purple_text));
        } else if ("BAI_DOC".equals(item.loai)) {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_green);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.success));
        } else if ("BAI_TAP".equals(item.loai)) {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_amber);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.warning));
        } else {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_blue);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.primary_dark));
        }
        holder.tvSubtitle.setText(item.maLop + " • "
                + (TextUtils.isEmpty(item.tenKhoaHoc) ? "--" : item.tenKhoaHoc));
        StringBuilder meta = new StringBuilder("Đăng ").append(FormatUtils.dateTime(item.ngayDang));
        if (!TextUtils.isEmpty(item.dungLuong)) meta.append(" • ").append(item.dungLuong);
        if (!TextUtils.isEmpty(item.duongDan)) meta.append(" • ").append(item.duongDan);
        holder.tvMeta.setText(meta.toString());
        if (TextUtils.isEmpty(item.moTa)) {
            holder.tvBody.setVisibility(View.GONE);
        } else {
            holder.tvBody.setText(item.moTa);
            holder.tvBody.setVisibility(View.VISIBLE);
        }
    }

    private void showDetail(Material item) {
        StringBuilder sb = new StringBuilder();
        sb.append("Lớp: ").append(item.maLop).append(" • ")
                .append(TextUtils.isEmpty(item.tenKhoaHoc) ? "--" : item.tenKhoaHoc).append("\n")
                .append("Loại: ").append(typeLabel(item.loai));
        if (!TextUtils.isEmpty(item.dungLuong)) sb.append(" • Dung lượng: ").append(item.dungLuong);
        sb.append("\nNgày đăng: ").append(FormatUtils.dateTime(item.ngayDang));
        if (!TextUtils.isEmpty(item.duongDan)) sb.append("\nĐường dẫn: ").append(item.duongDan);
        if (!TextUtils.isEmpty(item.moTa)) sb.append("\n\nMô tả: ").append(item.moTa);
        if ("HUY".equals(item.trangThaiLop)) sb.append("\n\n(Lớp đã bị hủy)");
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(item.tieuDe == null ? "Tài liệu" : item.tieuDe)
                .setMessage(sb.toString())
                .setPositiveButton("Sửa", (d, which) -> openForm(item))
                .setNeutralButton("Xóa", (d, which) -> confirmDelete(item))
                .setNegativeButton("Đóng", null)
                .show();
        View messageView = dialog.findViewById(android.R.id.message);
        if (messageView instanceof TextView) {
            TextView tvMessage = (TextView) messageView;
            Linkify.addLinks(tvMessage, Linkify.WEB_URLS);
            tvMessage.setMovementMethod(android.text.method.LinkMovementMethod.getInstance());
        }
    }

    private void confirmDelete(Material item) {
        new AlertDialog.Builder(this)
                .setTitle("Xóa tài liệu")
                .setMessage("Xóa tài liệu \"" + item.tieuDe + "\" của lớp " + item.maLop + "?\n"
                        + "Học viên sẽ không còn thấy tài liệu này trên ứng dụng.")
                .setPositiveButton("Xóa", (dialog, which) ->
                        ApiClient.getService().deleteMaterial(item.id).enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (isFinishing() || isDestroyed()) return;
                                if (response.isSuccessful()) {
                                    Toast.makeText(MaterialManageActivity.this,
                                            "Đã xóa tài liệu", Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa tài liệu #" + item.id + " lớp " + item.lopId);
                                    loadMaterials();
                                } else if (response.code() == 401) {
                                    session.logout();
                                    goLogin();
                                } else {
                                    Toast.makeText(MaterialManageActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                if (isFinishing() || isDestroyed()) return;
                                Toast.makeText(MaterialManageActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        }))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void openForm(Material editing) {
        final List<LopHoc> active = ClassOptions.activeOnly(classes);
        if (editing == null && active.isEmpty()) {
            Toast.makeText(this, "Chưa có lớp học khả dụng để thêm tài liệu", Toast.LENGTH_LONG).show();
            loadClasses();
            return;
        }
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_material, null, false);
        TextInputLayout tilLop = view.findViewById(R.id.tilLop);
        MaterialAutoCompleteTextView actLop = view.findViewById(R.id.actLop);
        TextInputLayout tilTieuDe = view.findViewById(R.id.tilTieuDe);
        TextInputEditText edtTieuDe = view.findViewById(R.id.edtTieuDe);
        MaterialAutoCompleteTextView actLoai = view.findViewById(R.id.actLoai);
        TextInputEditText edtDungLuong = view.findViewById(R.id.edtDungLuong);
        TextInputEditText edtDuongDan = view.findViewById(R.id.edtDuongDan);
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
                actLoai.setError(null);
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
        } else {
            tilLop.setVisibility(View.GONE);
            edtTieuDe.setText(editing.tieuDe);
            int typeIdx = typeIndex(editing.loai);
            selectedLoai[0] = TYPE_CODES[typeIdx];
            actLoai.setText(TYPE_LABELS[typeIdx], false);
            edtDungLuong.setText(editing.dungLuong);
            edtDuongDan.setText(editing.duongDan);
            edtMoTa.setText(editing.moTa);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(editing == null
                        ? "Thêm tài liệu"
                        : "Sửa tài liệu • " + editing.maLop)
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
                tilMoTa.setError(null);
                tvError.setVisibility(View.GONE);

                String tieuDe = text(edtTieuDe);
                String dungLuong = text(edtDungLuong);
                String duongDan = text(edtDuongDan);
                String moTa = text(edtMoTa);
                boolean valid = true;
                if (editing == null && selectedLopId[0] == null) {
                    tilLop.setError("Chọn lớp học");
                    valid = false;
                }
                if (tieuDe.length() < 1 || tieuDe.length() > 200) {
                    tilTieuDe.setError("Tiêu đề tài liệu phải từ 1 đến 200 ký tự");
                    valid = false;
                }
                if (dungLuong.length() > 30) {
                    Toast.makeText(MaterialManageActivity.this,
                            "Dung lượng tối đa 30 ký tự", Toast.LENGTH_SHORT).show();
                    valid = false;
                }
                if (duongDan.length() > 500) {
                    Toast.makeText(MaterialManageActivity.this,
                            "Đường dẫn tối đa 500 ký tự", Toast.LENGTH_SHORT).show();
                    valid = false;
                } else if (duongDan.matches(".*\\s.*")) {
                    Toast.makeText(MaterialManageActivity.this,
                            "Đường dẫn không được chứa khoảng trắng", Toast.LENGTH_SHORT).show();
                    valid = false;
                }
                if (moTa.length() > 500) {
                    tilMoTa.setError("Mô tả tối đa 500 ký tự");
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
                body.put("dung_luong", dungLuong);
                body.put("duong_dan", duongDan);
                Call<Object> call = editing == null
                        ? ApiClient.getService().createMaterial(body)
                        : ApiClient.getService().updateMaterial(editing.id, body);
                call.enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(Call<Object> call, Response<Object> response) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        if (response.isSuccessful()) {
                            dialog.dismiss();
                            Toast.makeText(MaterialManageActivity.this,
                                    editing == null ? "Đã thêm tài liệu" : "Đã cập nhật tài liệu",
                                    Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Lưu tài liệu " + tieuDe);
                            loadMaterials();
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

    private void showDialogError(TextView tvError, String message) {
        tvError.setText(message);
        tvError.setVisibility(View.VISIBLE);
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

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
