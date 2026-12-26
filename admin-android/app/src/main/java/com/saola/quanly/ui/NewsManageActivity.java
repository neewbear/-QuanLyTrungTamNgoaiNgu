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
import com.google.android.material.checkbox.MaterialCheckBox;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.ContentAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.News;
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

/**
 * ADMIN quản lý tin tức hiển thị cho học viên & phụ huynh trên ứng dụng Client:
 * xem, đăng tin mới, sửa, xóa, ghim lên đầu.
 */
public class NewsManageActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private ContentAdapter<News> adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private TextInputEditText edtSearch;
    private final List<News> allItems = new ArrayList<>();

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        User user = session.getUser();
        if (user == null || !"ADMIN".equals(user.vaiTro)) {
            Toast.makeText(this, "Chỉ ADMIN được quản lý tin tức", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình quản lý tin tức");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Tin tức");
        toolbar.setNavigationOnClickListener(v -> finish());

        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText("Tin tức hiển thị trên ứng dụng học viên • Chạm để xem / sửa / xóa");

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setText("Đăng tin");
        fabAdd.setOnClickListener(v -> openForm(null));

        TextInputLayout tilSearch = findViewById(R.id.tilSearch);
        tilSearch.setVisibility(View.VISIBLE);
        tilSearch.setHint("Tìm theo tiêu đề, tóm tắt, danh mục");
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

        adapter = new ContentAdapter<>(this::bindItem, new ContentAdapter.Listener<News>() {
            @Override
            public void onClick(News item) {
                showDetail(item);
            }

            @Override
            public void onLongClick(News item) {
                confirmDelete(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::loadNews);
        loadNews();
    }

    private void loadNews() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getAdminNews(null).enqueue(new Callback<List<News>>() {
            @Override
            public void onResponse(Call<List<News>> call, Response<List<News>> response) {
                if (isFinishing() || isDestroyed()) return;
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    allItems.clear();
                    allItems.addAll(response.body());
                    applyFilter(text(edtSearch));
                    int pinned = 0;
                    for (News item : allItems) if (item.ghim) pinned++;
                    tvSubtitle.setText(allItems.size() + " tin tức • " + pinned
                            + " đang ghim • Học viên & phụ huynh xem trên ứng dụng");
                    Log.d(TAG, "Tải " + allItems.size() + " tin tức");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<News>> call, Throwable t) {
                if (isFinishing() || isDestroyed()) return;
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void applyFilter(String query) {
        String keyword = query == null ? "" : query.trim().toLowerCase(Locale.US);
        List<News> filtered = new ArrayList<>();
        for (News item : allItems) {
            if (keyword.isEmpty()
                    || contains(item.tieuDe, keyword)
                    || contains(item.tomTat, keyword)
                    || contains(item.danhMuc, keyword)) {
                filtered.add(item);
            }
        }
        adapter.setData(filtered);
        tvEmpty.setText(allItems.isEmpty()
                ? "Chưa có tin tức nào. Bấm Đăng tin để tạo mới."
                : "Không tìm thấy tin tức phù hợp");
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void bindItem(ContentAdapter.VH holder, News item) {
        Context ctx = holder.itemView.getContext();
        holder.tvTitle.setText(TextUtils.isEmpty(item.tieuDe) ? "--" : item.tieuDe);
        if (item.ghim) {
            holder.tvBadge.setText("Đã ghim");
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_amber);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.warning));
        } else {
            holder.tvBadge.setText(TextUtils.isEmpty(item.danhMuc) ? "Tin tức" : item.danhMuc);
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_blue);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.primary_dark));
        }
        String subtitle = "Đăng lúc " + FormatUtils.dateTime(item.ngayDang)
                + " • " + (TextUtils.isEmpty(item.danhMuc) ? "Tin tức" : item.danhMuc);
        holder.tvSubtitle.setText(subtitle);
        if (TextUtils.isEmpty(item.tomTat)) {
            holder.tvMeta.setVisibility(View.GONE);
        } else {
            holder.tvMeta.setText(item.tomTat);
            holder.tvMeta.setVisibility(View.VISIBLE);
        }
        if (TextUtils.isEmpty(item.noiDung)) {
            holder.tvBody.setVisibility(View.GONE);
        } else {
            holder.tvBody.setText(item.noiDung);
            holder.tvBody.setVisibility(View.VISIBLE);
        }
    }

    private void showDetail(News item) {
        StringBuilder sb = new StringBuilder();
        sb.append("Danh mục: ").append(TextUtils.isEmpty(item.danhMuc) ? "Tin tức" : item.danhMuc)
                .append(item.ghim ? " • Đã ghim lên đầu" : "")
                .append("\nĐăng lúc: ").append(FormatUtils.dateTime(item.ngayDang));
        if (!TextUtils.isEmpty(item.tomTat)) sb.append("\n\nTóm tắt: ").append(item.tomTat);
        sb.append("\n\n").append(item.noiDung == null ? "" : item.noiDung);
        new AlertDialog.Builder(this)
                .setTitle(item.tieuDe == null ? "Tin tức" : item.tieuDe)
                .setMessage(sb.toString())
                .setPositiveButton("Sửa", (d, which) -> openForm(item))
                .setNeutralButton("Xóa", (d, which) -> confirmDelete(item))
                .setNegativeButton("Đóng", null)
                .show();
    }

    private void confirmDelete(News item) {
        new AlertDialog.Builder(this)
                .setTitle("Xóa tin tức")
                .setMessage("Xóa tin \"" + item.tieuDe + "\"?\n"
                        + "Học viên và phụ huynh sẽ không còn thấy tin này trên ứng dụng.")
                .setPositiveButton("Xóa", (dialog, which) ->
                        ApiClient.getService().deleteNews(item.id).enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                if (isFinishing() || isDestroyed()) return;
                                if (response.isSuccessful()) {
                                    Toast.makeText(NewsManageActivity.this,
                                            "Đã xóa tin tức", Toast.LENGTH_SHORT).show();
                                    Log.d(TAG, "Đã xóa tin tức #" + item.id);
                                    loadNews();
                                } else if (response.code() == 401) {
                                    session.logout();
                                    goLogin();
                                } else {
                                    Toast.makeText(NewsManageActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                if (isFinishing() || isDestroyed()) return;
                                Toast.makeText(NewsManageActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        }))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void openForm(News editing) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_news, null, false);
        TextInputLayout tilTieuDe = view.findViewById(R.id.tilTieuDe);
        TextInputEditText edtTieuDe = view.findViewById(R.id.edtTieuDe);
        TextInputEditText edtDanhMuc = view.findViewById(R.id.edtDanhMuc);
        MaterialCheckBox chkGhim = view.findViewById(R.id.chkGhim);
        TextInputLayout tilTomTat = view.findViewById(R.id.tilTomTat);
        TextInputEditText edtTomTat = view.findViewById(R.id.edtTomTat);
        TextInputLayout tilNoiDung = view.findViewById(R.id.tilNoiDung);
        TextInputEditText edtNoiDung = view.findViewById(R.id.edtNoiDung);
        TextView tvError = view.findViewById(R.id.tvError);

        if (editing == null) {
            edtDanhMuc.setText("Tin tức");
        } else {
            edtTieuDe.setText(editing.tieuDe);
            edtDanhMuc.setText(editing.danhMuc);
            chkGhim.setChecked(editing.ghim);
            edtTomTat.setText(editing.tomTat);
            edtNoiDung.setText(editing.noiDung);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(editing == null ? "Đăng tin tức" : "Sửa tin tức")
                .setView(view)
                .setPositiveButton("Lưu", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                tilTieuDe.setError(null);
                tilTomTat.setError(null);
                tilNoiDung.setError(null);
                tvError.setVisibility(View.GONE);

                String tieuDe = text(edtTieuDe);
                String danhMuc = text(edtDanhMuc);
                String tomTat = text(edtTomTat);
                String noiDung = text(edtNoiDung);
                boolean valid = true;
                if (tieuDe.length() < 3 || tieuDe.length() > 250) {
                    tilTieuDe.setError("Tiêu đề tin tức phải từ 3 đến 250 ký tự");
                    valid = false;
                }
                if (danhMuc.length() > 50) {
                    Toast.makeText(NewsManageActivity.this,
                            "Danh mục tối đa 50 ký tự", Toast.LENGTH_SHORT).show();
                    valid = false;
                }
                if (tomTat.length() > 500) {
                    tilTomTat.setError("Tóm tắt tối đa 500 ký tự");
                    valid = false;
                }
                if (noiDung.length() < 10 || noiDung.length() > 20000) {
                    tilNoiDung.setError("Nội dung tin tức phải từ 10 đến 20000 ký tự");
                    valid = false;
                }
                if (!valid) return;

                submitting[0] = true;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                Map<String, Object> body = new HashMap<>();
                body.put("tieu_de", tieuDe);
                body.put("tom_tat", tomTat);
                body.put("noi_dung", noiDung);
                body.put("danh_muc", danhMuc);
                body.put("ghim", chkGhim.isChecked());
                Call<Object> call = editing == null
                        ? ApiClient.getService().createNews(body)
                        : ApiClient.getService().updateNews(editing.id, body);
                call.enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(Call<Object> call, Response<Object> response) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                        if (response.isSuccessful()) {
                            dialog.dismiss();
                            Toast.makeText(NewsManageActivity.this,
                                    editing == null ? "Đã đăng tin tức" : "Đã cập nhật tin tức",
                                    Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Lưu tin tức " + tieuDe);
                            loadNews();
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
