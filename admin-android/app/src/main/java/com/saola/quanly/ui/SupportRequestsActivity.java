package com.saola.quanly.ui;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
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
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.ContentAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.SupportRequest;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

/**
 * ADMIN xem và phản hồi yêu cầu hỗ trợ do học viên / phụ huynh gửi từ ứng dụng Client.
 * Trạng thái: Moi -> DangXuLy -> DaXuLy (bắt buộc có phản hồi khi hoàn tất).
 */
public class SupportRequestsActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private ContentAdapter<SupportRequest> adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private String currentFilter = null; // null = tất cả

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
            Toast.makeText(this, "Chỉ ADMIN được xử lý yêu cầu hỗ trợ", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_support_requests);
        Log.d(TAG, "Mở màn hình yêu cầu hỗ trợ");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setNavigationOnClickListener(v -> finish());
        tvSubtitle = findViewById(R.id.tvSubtitle);
        swipeRefresh = findViewById(R.id.swipeRefresh);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        ChipGroup chipGroup = findViewById(R.id.chipGroup);

        adapter = new ContentAdapter<>(this::bindItem, new ContentAdapter.Listener<SupportRequest>() {
            @Override
            public void onClick(SupportRequest item) {
                showReplyDialog(item);
            }

            @Override
            public void onLongClick(SupportRequest item) {
                showReplyDialog(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);

        chipGroup.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (checkedIds == null || checkedIds.isEmpty()) return;
            int id = checkedIds.get(0);
            if (id == R.id.chipMoi) {
                currentFilter = "moi";
            } else if (id == R.id.chipDangXuLy) {
                currentFilter = "dang_xu_ly";
            } else if (id == R.id.chipDaXuLy) {
                currentFilter = "da_xu_ly";
            } else {
                currentFilter = null;
            }
            loadRequests();
        });

        swipeRefresh.setOnRefreshListener(this::loadRequests);
        loadRequests();
    }

    private void loadRequests() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getSupportRequests(currentFilter, null)
                .enqueue(new Callback<List<SupportRequest>>() {
                    @Override
                    public void onResponse(Call<List<SupportRequest>> call,
                                           Response<List<SupportRequest>> response) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        if (response.isSuccessful() && response.body() != null) {
                            List<SupportRequest> list = response.body();
                            adapter.setData(list);
                            int moi = 0, dangXuLy = 0, daXuLy = 0;
                            for (SupportRequest item : list) {
                                if ("Moi".equals(item.trangThai)) moi++;
                                else if ("DangXuLy".equals(item.trangThai)) dangXuLy++;
                                else if ("DaXuLy".equals(item.trangThai)) daXuLy++;
                            }
                            tvSubtitle.setText(list.size() + " yêu cầu • " + moi + " mới • "
                                    + dangXuLy + " đang xử lý • " + daXuLy + " đã xử lý");
                            tvEmpty.setText(currentFilter == null
                                    ? "Chưa có yêu cầu hỗ trợ nào từ học viên"
                                    : "Không có yêu cầu hỗ trợ ở trạng thái này");
                            tvEmpty.setVisibility(list.isEmpty() ? View.VISIBLE : View.GONE);
                            Log.d(TAG, "Tải " + list.size() + " yêu cầu hỗ trợ");
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<SupportRequest>> call, Throwable t) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void bindItem(ContentAdapter.VH holder, SupportRequest item) {
        Context ctx = holder.itemView.getContext();
        holder.tvTitle.setText(TextUtils.isEmpty(item.tieuDe) ? "--" : item.tieuDe);
        holder.tvBadge.setText(statusLabel(item.trangThai));
        if ("DaXuLy".equals(item.trangThai)) {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_green);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.success));
        } else if ("DangXuLy".equals(item.trangThai)) {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_blue);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.primary_dark));
        } else {
            holder.tvBadge.setBackgroundResource(R.drawable.bg_stat_amber);
            holder.tvBadge.setTextColor(ContextCompat.getColor(ctx, R.color.warning));
        }
        String sender = TextUtils.isEmpty(item.hoTen) ? "--" : item.hoTen;
        if (!TextUtils.isEmpty(item.tenDangNhap)) sender += " (@" + item.tenDangNhap + ")";
        holder.tvSubtitle.setText(sender + " • " + roleLabel(item.vaiTro) + " • " + typeLabel(item.loai));
        holder.tvMeta.setText("Gửi lúc " + FormatUtils.dateTime(item.ngayTao)
                + (TextUtils.isEmpty(item.ngayCapNhat) ? ""
                : " • Cập nhật " + FormatUtils.dateTime(item.ngayCapNhat)));
        if (TextUtils.isEmpty(item.noiDung)) {
            holder.tvBody.setVisibility(View.GONE);
        } else {
            holder.tvBody.setText(item.noiDung);
            holder.tvBody.setVisibility(View.VISIBLE);
        }
    }

    private String buildInfo(SupportRequest item) {
        StringBuilder sb = new StringBuilder();
        sb.append("Người gửi: ").append(TextUtils.isEmpty(item.hoTen) ? "--" : item.hoTen);
        if (!TextUtils.isEmpty(item.tenDangNhap)) sb.append(" (@").append(item.tenDangNhap).append(")");
        sb.append("\nVai trò: ").append(roleLabel(item.vaiTro))
                .append(" • Loại: ").append(typeLabel(item.loai))
                .append("\nGửi lúc: ").append(FormatUtils.dateTime(item.ngayTao));
        if (!TextUtils.isEmpty(item.ngayCapNhat)) {
            sb.append(" • Cập nhật: ").append(FormatUtils.dateTime(item.ngayCapNhat));
        }
        sb.append("\nTrạng thái: ").append(statusLabel(item.trangThai))
                .append("\nTiêu đề: ").append(item.tieuDe == null ? "--" : item.tieuDe)
                .append("\n\nNội dung:\n").append(item.noiDung == null ? "--" : item.noiDung);
        if (!TextUtils.isEmpty(item.phanHoi)) {
            sb.append("\n\nPhản hồi hiện tại:\n").append(item.phanHoi);
        }
        return sb.toString();
    }

    private void showReplyDialog(SupportRequest item) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_support_reply, null, false);
        TextView tvInfo = view.findViewById(R.id.tvInfo);
        TextInputLayout tilPhanHoi = view.findViewById(R.id.tilPhanHoi);
        TextInputEditText edtPhanHoi = view.findViewById(R.id.edtPhanHoi);
        TextView tvError = view.findViewById(R.id.tvError);
        tvInfo.setText(buildInfo(item));
        if (!TextUtils.isEmpty(item.phanHoi)) {
            edtPhanHoi.setText(item.phanHoi);
            edtPhanHoi.setSelection(edtPhanHoi.getText() == null ? 0 : edtPhanHoi.getText().length());
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Phản hồi yêu cầu hỗ trợ")
                .setView(view)
                .setPositiveButton("Hoàn tất & gửi", null)
                .setNeutralButton("Đang xử lý", null)
                .setNegativeButton("Đóng", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> submitReply(
                    dialog, item, tilPhanHoi, edtPhanHoi, tvError, submitting, "DaXuLy"));
            dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener(v -> submitReply(
                    dialog, item, tilPhanHoi, edtPhanHoi, tvError, submitting, "DangXuLy"));
        });
        dialog.show();
    }

    private void submitReply(AlertDialog dialog, SupportRequest item, TextInputLayout tilPhanHoi,
                             TextInputEditText edtPhanHoi, TextView tvError,
                             boolean[] submitting, String trangThai) {
        if (submitting[0]) return;
        tilPhanHoi.setError(null);
        tvError.setVisibility(View.GONE);
        String raw = edtPhanHoi.getText() == null ? "" : edtPhanHoi.getText().toString().trim();
        if (raw.length() > 2000) {
            tilPhanHoi.setError("Phản hồi tối đa 2000 ký tự");
            return;
        }
        if ("DaXuLy".equals(trangThai) && raw.isEmpty()) {
            tilPhanHoi.setError("Nhập phản hồi cho người gửi trước khi hoàn tất");
            edtPhanHoi.requestFocus();
            return;
        }

        submitting[0] = true;
        setButtonsEnabled(dialog, false);
        Map<String, Object> body = new HashMap<>();
        body.put("trang_thai", trangThai);
        body.put("phan_hoi", raw);
        ApiClient.getService().processSupportRequest(item.id, body)
                .enqueue(new Callback<SupportRequest>() {
                    @Override
                    public void onResponse(Call<SupportRequest> call,
                                           Response<SupportRequest> response) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        setButtonsEnabled(dialog, true);
                        if (response.isSuccessful()) {
                            dialog.dismiss();
                            Toast.makeText(SupportRequestsActivity.this,
                                    "DaXuLy".equals(trangThai)
                                            ? "Đã gửi phản hồi và hoàn tất yêu cầu"
                                            : "Đã chuyển yêu cầu sang Đang xử lý",
                                    Toast.LENGTH_SHORT).show();
                            Log.d(TAG, "Xử lý yêu cầu hỗ trợ #" + item.id + " -> " + trangThai);
                            loadRequests();
                        } else if (response.code() == 401) {
                            dialog.dismiss();
                            session.logout();
                            goLogin();
                        } else {
                            showDialogError(tvError, ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<SupportRequest> call, Throwable t) {
                        submitting[0] = false;
                        if (isFinishing() || isDestroyed()) return;
                        setButtonsEnabled(dialog, true);
                        showDialogError(tvError, ApiUtils.networkMessage(t));
                    }
                });
    }

    private void setButtonsEnabled(AlertDialog dialog, boolean enabled) {
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(enabled);
        dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setEnabled(enabled);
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

    private String statusLabel(String status) {
        if ("DaXuLy".equals(status)) return "Đã xử lý";
        if ("DangXuLy".equals(status)) return "Đang xử lý";
        return "Mới";
    }

    private String typeLabel(String loai) {
        if ("GOP_Y".equals(loai)) return "Góp ý";
        if ("BAO_LOI".equals(loai)) return "Báo lỗi";
        return "Hỗ trợ";
    }

    private String roleLabel(String vaiTro) {
        if ("HOC_VIEN".equals(vaiTro)) return "Học viên";
        if ("PHU_HUYNH".equals(vaiTro)) return "Phụ huynh";
        if ("GIAO_VIEN".equals(vaiTro)) return "Giáo viên";
        if ("ADMIN".equals(vaiTro)) return "Quản trị viên";
        return vaiTro == null ? "--" : vaiTro;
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
