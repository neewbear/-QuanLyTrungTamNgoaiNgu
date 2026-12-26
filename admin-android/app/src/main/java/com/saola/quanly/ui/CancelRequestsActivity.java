package com.saola.quanly.ui;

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
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.CancelRequestAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.User;
import com.saola.quanly.model.YeuCauHuyDangKy;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

/**
 * ADMIN duyệt / từ chối yêu cầu hủy đăng ký do học viên gửi kèm lý do.
 * Duyệt: hệ thống hoàn học phí đã thu (nếu lớp chưa khai giảng) và xóa ghi danh.
 * Từ chối: giữ nguyên ghi danh, lưu phản hồi cho học viên.
 */
public class CancelRequestsActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private CancelRequestAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private ChipGroup chipGroup;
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
            Toast.makeText(this, "Chỉ ADMIN được duyệt yêu cầu hủy đăng ký", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_cancel_requests);
        Log.d(TAG, "Mở màn hình duyệt yêu cầu hủy đăng ký");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setNavigationOnClickListener(v -> finish());
        tvSubtitle = findViewById(R.id.tvSubtitle);
        swipeRefresh = findViewById(R.id.swipeRefresh);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        chipGroup = findViewById(R.id.chipGroup);

        adapter = new CancelRequestAdapter(new CancelRequestAdapter.Listener() {
            @Override
            public void onApprove(YeuCauHuyDangKy item) {
                showApproveDialog(item);
            }

            @Override
            public void onReject(YeuCauHuyDangKy item) {
                showRejectDialog(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);

        chipGroup.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (checkedIds == null || checkedIds.isEmpty()) return;
            int id = checkedIds.get(0);
            if (id == R.id.chipPending) {
                currentFilter = "cho_duyet";
            } else if (id == R.id.chipApproved) {
                currentFilter = "da_duyet";
            } else if (id == R.id.chipRejected) {
                currentFilter = "tu_choi";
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
        ApiClient.getService().getCancelRequests(currentFilter).enqueue(new Callback<List<YeuCauHuyDangKy>>() {
            @Override
            public void onResponse(Call<List<YeuCauHuyDangKy>> call, Response<List<YeuCauHuyDangKy>> response) {
                if (isFinishing() || isDestroyed()) return;
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    List<YeuCauHuyDangKy> list = response.body();
                    adapter.setData(list);
                    int pending = 0;
                    for (YeuCauHuyDangKy item : list) {
                        if (item.isPending()) pending++;
                    }
                    if (currentFilter == null) {
                        tvSubtitle.setText(list.size() + " yêu cầu • " + pending
                                + " chờ duyệt • Duyệt mới thực sự hủy đăng ký");
                    } else if ("cho_duyet".equals(currentFilter)) {
                        tvSubtitle.setText(pending + " yêu cầu đang chờ duyệt • Duyệt mới thực sự hủy đăng ký");
                    } else {
                        tvSubtitle.setText(list.size() + " yêu cầu đã xử lý");
                    }
                    tvEmpty.setText("Không có yêu cầu hủy đăng ký nào");
                    tvEmpty.setVisibility(list.isEmpty() ? View.VISIBLE : View.GONE);
                    Log.d(TAG, "Tải " + list.size() + " yêu cầu hủy đăng ký");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<YeuCauHuyDangKy>> call, Throwable t) {
                if (isFinishing() || isDestroyed()) return;
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private void showError(String message) {
        tvSubtitle.setText("Lỗi tải dữ liệu");
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private String buildInfo(YeuCauHuyDangKy item) {
        return item.hoTen + " • " + item.maLop + "\n"
                + item.tenKhoaHoc + "\n"
                + "Khai giảng: " + FormatUtils.date(item.khaiGiang)
                + " • Lớp: " + FormatUtils.statusLabel(item.trangThaiLop) + "\n"
                + "Học phí: " + FormatUtils.money(item.hocPhi)
                + " • Đã thu: " + FormatUtils.money(item.daDong) + "\n"
                + "Lý do hủy: " + item.lyDo + "\n"
                + "Gửi lúc: " + FormatUtils.dateTime(item.ngayTao);
    }

    private View inflateResponseDialog(YeuCauHuyDangKy item, String hint) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_cancel_response, null, false);
        TextView tvInfo = view.findViewById(R.id.tvInfo);
        TextInputLayout tilPhanHoi = view.findViewById(R.id.tilPhanHoi);
        tvInfo.setText(buildInfo(item));
        tilPhanHoi.setHint(hint);
        return view;
    }

    private void showApproveDialog(YeuCauHuyDangKy item) {
        double daDong = FormatUtils.parseDouble(item.daDong);
        String hint = "Phản hồi cho học viên (không bắt buộc)";
        View view = inflateResponseDialog(item, hint);
        TextInputEditText edtPhanHoi = view.findViewById(R.id.edtPhanHoi);

        String message = "Duyệt yêu cầu hủy đăng ký của " + item.hoTen + "?\n\n"
                + "Hệ thống sẽ xóa ghi danh khỏi lớp " + item.maLop
                + (daDong > 0
                ? " và hoàn lại " + FormatUtils.money(daDong) + " học phí đã thu (lớp chưa khai giảng)."
                : " (chưa thu học phí nên không phát sinh hoàn tiền).")
                + "\nHành động này không thể hoàn tác.";

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Duyệt hủy đăng ký")
                .setMessage(message)
                .setView(view)
                .setPositiveButton("Duyệt hủy", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            TextInputLayout tilPhanHoi = view.findViewById(R.id.tilPhanHoi);
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                String raw = edtPhanHoi.getText() == null ? "" : edtPhanHoi.getText().toString().trim();
                if (raw.length() > 500) {
                    tilPhanHoi.setError("Phản hồi tối đa 500 ký tự");
                    return;
                }
                tilPhanHoi.setError(null);
                submitting[0] = true;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                Map<String, Object> body = new HashMap<>();
                if (!TextUtils.isEmpty(raw)) body.put("phan_hoi", raw);
                ApiClient.getService().approveCancelRequest(item.id, body)
                        .enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                submitting[0] = false;
                                if (isFinishing() || isDestroyed()) return;
                                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                if (response.isSuccessful()) {
                                    dialog.dismiss();
                                    String msg = "Đã duyệt hủy đăng ký lớp " + item.maLop
                                            + (daDong > 0 ? " • Hoàn " + FormatUtils.money(daDong) : "");
                                    Toast.makeText(CancelRequestsActivity.this, msg, Toast.LENGTH_LONG).show();
                                    Log.d(TAG, "Duyệt yêu cầu hủy #" + item.id + " ghi danh " + item.ghiDanhId);
                                    loadRequests();
                                } else {
                                    Toast.makeText(CancelRequestsActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                submitting[0] = false;
                                if (isFinishing() || isDestroyed()) return;
                                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                Toast.makeText(CancelRequestsActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        });
            });
        });
        dialog.show();
    }

    private void showRejectDialog(YeuCauHuyDangKy item) {
        View view = inflateResponseDialog(item, "Lý do từ chối / phản hồi cho học viên (không bắt buộc)");
        TextInputEditText edtPhanHoi = view.findViewById(R.id.edtPhanHoi);
        TextInputLayout tilPhanHoi = view.findViewById(R.id.tilPhanHoi);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Từ chối hủy đăng ký")
                .setMessage("Từ chối yêu cầu hủy đăng ký của " + item.hoTen + "?\n\n"
                        + "Học viên sẽ tiếp tục được giữ trong lớp " + item.maLop
                        + " và nhận được phản hồi của trung tâm.")
                .setView(view)
                .setPositiveButton("Từ chối", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                String raw = edtPhanHoi.getText() == null ? "" : edtPhanHoi.getText().toString().trim();
                if (raw.length() > 500) {
                    tilPhanHoi.setError("Phản hồi tối đa 500 ký tự");
                    return;
                }
                tilPhanHoi.setError(null);
                submitting[0] = true;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                Map<String, Object> body = new HashMap<>();
                if (!TextUtils.isEmpty(raw)) body.put("phan_hoi", raw);
                ApiClient.getService().rejectCancelRequest(item.id, body)
                        .enqueue(new Callback<Object>() {
                            @Override
                            public void onResponse(Call<Object> call, Response<Object> response) {
                                submitting[0] = false;
                                if (isFinishing() || isDestroyed()) return;
                                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                if (response.isSuccessful()) {
                                    dialog.dismiss();
                                    Toast.makeText(CancelRequestsActivity.this,
                                            "Đã từ chối yêu cầu hủy • Giữ nguyên ghi danh lớp " + item.maLop,
                                            Toast.LENGTH_LONG).show();
                                    Log.d(TAG, "Từ chối yêu cầu hủy #" + item.id + " ghi danh " + item.ghiDanhId);
                                    loadRequests();
                                } else {
                                    Toast.makeText(CancelRequestsActivity.this,
                                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                }
                            }

                            @Override
                            public void onFailure(Call<Object> call, Throwable t) {
                                submitting[0] = false;
                                if (isFinishing() || isDestroyed()) return;
                                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                Toast.makeText(CancelRequestsActivity.this,
                                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                            }
                        });
            });
        });
        dialog.show();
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
