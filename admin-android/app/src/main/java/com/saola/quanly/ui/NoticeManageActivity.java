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
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.Notice;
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
 * Quản lý thông báo lớp (ADMIN: mọi lớp; GIÁO VIÊN: lớp mình dạy).
 * Đăng thông báo mới hoặc xóa thông báo; học viên lớp nhận thông báo trên ứng dụng Client.
 */
public class NoticeManageActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private ContentAdapter<Notice> adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private TextInputEditText edtSearch;
    private Chip chipFilterClass;
    private final List<Notice> allItems = new ArrayList<>();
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
            Toast.makeText(this, "Tài khoản không có quyền quản lý thông báo lớp", Toast.LENGTH_LONG).show();
            finish();
            return;
        }
        boolean admin = ClassOptions.isAdmin(user);

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình quản lý thông báo lớp");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Thông báo lớp");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText(admin
                ? "Thông báo lớp gửi tới học viên • Chạm để xem / xóa"
                : "Thông báo các lớp bạn dạy • Chạm để xem / xóa");

        chipFilterClass = findViewById(R.id.chipFilterClass);
        chipFilterClass.setVisibility(View.VISIBLE);
        chipFilterClass.setOnClickListener(v -> ClassOptions.showFilterDialog(this, classes,
                filterLopId, lopId -> {
                    filterLopId = lopId;
                    updateFilterChip();
                    loadNotices();
                }));

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setText("Đăng thông báo");
        fabAdd.setOnClickListener(v -> openCreateDialog());

        TextInputLayout tilSearch = findViewById(R.id.tilSearch);
        tilSearch.setVisibility(View.VISIBLE);
        tilSearch.setHint("Tìm theo tiêu đề, nội dung, mã lớp");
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

        adapter = new ContentAdapter<>(this::bindItem, new ContentAdapter.Listener<Notice>() {
            @Override
            public void onClick(Notice item) {
                showDetail(item);
            }

            @Override
            public void onLongClick(Notice item) {
                confirmDelete(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::reloadAll);

        loadClasses();
        loadNotices();
    }

    private void reloadAll() {
        loadClasses();
        loadNotices();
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

    private void loadNotices() {
        if (progressBar == null) return;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getAdminNotices(filterLopId > 0 ? filterLopId : null)
                .enqueue(new Callback<List<Notice>>() {
                    @Override
                    public void onResponse(Call<List<Notice>> call, Response<List<Notice>> response) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        if (response.isSuccessful() && response.body() != null) {
                            allItems.clear();
                            allItems.addAll(response.body());
                            applyFilter(text(edtSearch));
                            tvSubtitle.setText(allItems.size() + " thông báo"
                                    + (filterLopId > 0 ? " • Đang lọc theo lớp" : "")
                                    + " • Học viên chỉ thấy thông báo của lớp mình");
                            Log.d(TAG, "Tải " + allItems.size() + " thông báo lớp");
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<Notice>> call, Throwable t) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void applyFilter(String query) {
        String keyword = query == null ? "" : query.trim().toLowerCase(Locale.US);
        List<Notice> filtered = new ArrayList<>();
        for (Notice item : allItems) {
            if (keyword.isEmpty()
                    || contains(item.tieuDe, keyword)
                    || contains(item.noiDung, keyword)
                    || contains(item.maLop, keyword)
                    || contains(item.tenKhoaHoc, keyword)) {
                filtered.add(item);
            }
        }
        adapter.setData(filtered);
        tvEmpty.setText(allItems.isEmpty()
                ? "Chưa có thông báo lớp nào. Bấm Đăng thông báo để tạo mới."
                : "Không tìm thấy thông báo phù hợp");
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void bindItem(ContentAdapter.VH holder, Notice item) {
        Context ctx = holder.itemView.getContext();
        holder.tvTitle.setText(TextUtils.isEmpty(item.tieuDe) ? "--" : item.tieuDe);
        holder.tvBadge.setText(TextUtils.isEmpty(item.maLop) ? "--" : item.maLop);
        holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_blue);
        holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.primary_dark));
        holder.tvSubtitle.setText(TextUtils.isEmpty(item.tenKhoaHoc)
                ? "Lớp " + (item.maLop == null ? "--" : item.maLop) : item.tenKhoaHoc);
        holder.tvMeta.setText("Đăng lúc " + FormatUtils.dateTime(item.dangLuc)
                + " • " + item.soDaDoc + " học viên đã đọc");
        if (TextUtils.isEmpty(item.noiDung)) {
            holder.tvBody.setVisibility(View.GONE);
        } else {
            holder.tvBody.setText(item.noiDung);
            holder.tvBody.setVisibility(View.VISIBLE);
        }
    }

    private void showDetail(Notice item) {
        String message = "Lớp: " + (item.maLop == null ? "--" : item.maLop)
                + (TextUtils.isEmpty(item.tenKhoaHoc) ? "" : " • " + item.tenKhoaHoc) + "\n"
                + "Đăng lúc: " + FormatUtils.dateTime(item.dangLuc)
                + " • " + item.soDaDoc + " học viên đã đọc\n\n"
                + (item.noiDung == null ? "" : item.noiDung);
        new AlertDialog.Builder(this)
                .setTitle(item.tieuDe == null ? "Thông báo lớp" : item.tieuDe)
                .setMessage(message)
                .setPositiveButton("Xóa thông báo", (d, which) -> confirmDelete(item))
                .setNegativeButton("Đóng", null)
                .show();
    }

    private void confirmDelete(Notice item) {
        new AlertDialog.Builder(this)
                .setTitle("Xóa thông báo")
                .setMessage("Xóa thông báo \"" + item.tieuDe + "\" của lớp " + item.maLop + "?\n"
                        + "Học viên của lớp sẽ không còn thấy thông báo này trên ứng dụng.")
                .setPositiveButton("Xóa", (dialog, which) ->
                        ApiClient.getService().deleteNotice(item.id).enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (isFinishing() || isDestroyed()) return;
                                if (response.isSuccessful()) {
                                    Toast.makeText(NoticeManageActivity.this,
                                            "Đã xóa thông báo lớp " + item.maLop, Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa thông báo #" + item.id + " lớp " + item.lopId);
                                    loadNotices();
                                } else if (response.code() == 401) {
                                    session.logout();
                                    goLogin();
                                } else {
                                    Toast.makeText(NoticeManageActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                if (isFinishing() || isDestroyed()) return;
                                Toast.makeText(NoticeManageActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        }))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void openCreateDialog() {
        final List<LopHoc> active = ClassOptions.activeOnly(classes);
        if (active.isEmpty()) {
            Toast.makeText(this, "Chưa có lớp học khả dụng để đăng thông báo", Toast.LENGTH_LONG).show();
            loadClasses();
            return;
        }
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_notice, null, false);
        TextInputLayout tilLop = view.findViewById(R.id.tilLop);
        MaterialAutoCompleteTextView actLop = view.findViewById(R.id.actLop);
        TextInputLayout tilTieuDe = view.findViewById(R.id.tilTieuDe);
        TextInputEditText edtTieuDe = view.findViewById(R.id.edtTieuDe);
        TextInputLayout tilNoiDung = view.findViewById(R.id.tilNoiDung);
        TextInputEditText edtNoiDung = view.findViewById(R.id.edtNoiDung);
        TextView tvError = view.findViewById(R.id.tvError);

        List<String> labels = new ArrayList<>();
        for (LopHoc lop : active) labels.add(ClassOptions.label(lop));
        actLop.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, labels));
        final Integer[] selectedLopId = {null};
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

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Đăng thông báo lớp")
                .setView(view)
                .setPositiveButton("Đăng thông báo", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                tilLop.setError(null);
                tilTieuDe.setError(null);
                tilNoiDung.setError(null);
                tvError.setVisibility(View.GONE);

                String tieuDe = text(edtTieuDe);
                String noiDung = text(edtNoiDung);
                boolean valid = true;
                if (selectedLopId[0] == null) {
                    tilLop.setError("Chọn lớp học");
                    valid = false;
                }
                if (tieuDe.length() < 3 || tieuDe.length() > 200) {
                    tilTieuDe.setError("Tiêu đề phải từ 3 đến 200 ký tự");
                    valid = false;
                }
                if (noiDung.length() < 5 || noiDung.length() > 1000) {
                    tilNoiDung.setError("Nội dung phải từ 5 đến 1000 ký tự");
                    valid = false;
                }
                if (!valid) return;

                submitting[0] = true;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                Map<String, Object> body = new HashMap<>();
                body.put("lop_id", selectedLopId[0]);
                body.put("tieu_de", tieuDe);
                body.put("noi_dung", noiDung);
                ApiClient.getService().createNotice(body).enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(Call<Object> call, Response<Object> response) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        if (response.isSuccessful()) {
                            dialog.dismiss();
                            Toast.makeText(NoticeManageActivity.this,
                                    "Đã đăng thông báo lớp", Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Đăng thông báo lớp " + selectedLopId[0]);
                            loadNotices();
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
