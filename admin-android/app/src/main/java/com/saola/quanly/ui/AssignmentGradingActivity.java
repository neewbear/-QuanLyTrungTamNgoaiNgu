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
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.GradingAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.Assignment;
import com.saola.quanly.model.AssignmentGrading;
import com.saola.quanly.model.AssignmentSubmission;
import com.saola.quanly.model.User;
import com.saola.quanly.util.ClassOptions;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

/**
 * Chấm điểm bài làm của học viên cho một bài tập (ADMIN: mọi lớp; GIÁO VIÊN: lớp mình dạy).
 * Điểm hợp lệ từ 0 đến điểm tối đa của bài tập (tối đa 10); nhận xét tối đa 500 ký tự.
 */
public class AssignmentGradingActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_BAI_TAP_ID = "bai_tap_id";

    private SessionManager session;
    private GradingAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvInfo;
    private MaterialToolbar toolbar;
    private int baiTapId;
    private Assignment baiTap;
    private double diemToiDa = 10;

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
            Toast.makeText(this, "Tài khoản không có quyền chấm bài tập", Toast.LENGTH_LONG).show();
            finish();
            return;
        }
        baiTapId = getIntent().getIntExtra(EXTRA_BAI_TAP_ID, 0);
        if (baiTapId <= 0) {
            Toast.makeText(this, "Không xác định được bài tập cần chấm", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_assignment_grading);
        Log.d(TAG, "Mở màn hình chấm bài tập #" + baiTapId);

        toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Chấm bài");
        toolbar.setNavigationOnClickListener(v -> finish());
        tvInfo = findViewById(R.id.tvInfo);
        swipeRefresh = findViewById(R.id.swipeRefresh);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new GradingAdapter(this::showGradeDialog);
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::load);
        load();
    }

    private void load() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getAssignmentSubmissions(baiTapId)
                .enqueue(new Callback<AssignmentGrading>() {
                    @Override
                    public void onResponse(Call<AssignmentGrading> call,
                                           Response<AssignmentGrading> response) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        if (response.isSuccessful() && response.body() != null
                                && response.body().baiTap != null) {
                            bind(response.body());
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<AssignmentGrading> call, Throwable t) {
                        if (isFinishing() || isDestroyed()) return;
                        progressBar.setVisibility(View.GONE);
                        swipeRefresh.setRefreshing(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void bind(AssignmentGrading data) {
        baiTap = data.baiTap;
        diemToiDa = FormatUtils.parseDouble(baiTap.diemToiDa);
        if (diemToiDa <= 0) diemToiDa = 10;
        adapter.setDiemToiDa(diemToiDa);
        List<AssignmentSubmission> list = data.baiLam;
        int submitted = 0, graded = 0;
        if (list != null) {
            for (AssignmentSubmission s : list) {
                if (s.daNop()) submitted++;
                if (s.daCham()) graded++;
            }
        }
        toolbar.setTitle("Chấm bài • " + baiTap.maLop);
        StringBuilder info = new StringBuilder();
        info.append("Bài tập: ").append(baiTap.tieuDe).append("\n")
                .append("Lớp: ").append(baiTap.maLop).append(" • ")
                .append(TextUtils.isEmpty(baiTap.tenKhoaHoc) ? "--" : baiTap.tenKhoaHoc).append("\n")
                .append("Hạn nộp: ")
                .append(TextUtils.isEmpty(baiTap.hanNop) ? "Không giới hạn" : FormatUtils.dateTime(baiTap.hanNop))
                .append(" • Điểm tối đa: ").append(FormatUtils.heSo(diemToiDa)).append("\n")
                .append((list == null ? 0 : list.size())).append(" học viên • ")
                .append(submitted).append(" đã nộp • ").append(graded).append(" đã chấm");
        if (!TextUtils.isEmpty(baiTap.moTa)) {
            info.append("\n").append(baiTap.moTa);
        }
        tvInfo.setText(info.toString());
        adapter.setData(list);
        tvEmpty.setText("Lớp chưa có học viên đang học");
        tvEmpty.setVisibility(list == null || list.isEmpty() ? View.VISIBLE : View.GONE);
        Log.d(TAG, "Tải " + (list == null ? 0 : list.size()) + " học viên bài tập #" + baiTapId);
    }

    private void showGradeDialog(AssignmentSubmission item) {
        if (baiTap == null || item.baiLamId == null) return;
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_grade_submission, null, false);
        TextView tvInfoView = view.findViewById(R.id.tvInfo);
        TextInputLayout tilDiem = view.findViewById(R.id.tilDiem);
        TextInputEditText edtDiem = view.findViewById(R.id.edtDiem);
        TextInputLayout tilNhanXet = view.findViewById(R.id.tilNhanXet);
        TextInputEditText edtNhanXet = view.findViewById(R.id.edtNhanXet);
        TextView tvError = view.findViewById(R.id.tvError);

        String student = TextUtils.isEmpty(item.hoTen) ? "--" : item.hoTen;
        if (!TextUtils.isEmpty(item.tenDangNhap)) student += " (@" + item.tenDangNhap + ")";
        final String studentLabel = student;
        tvInfoView.setText("Học viên: " + studentLabel + "\n"
                + "Bài tập: " + baiTap.tieuDe + " • Tối đa "
                + FormatUtils.heSo(diemToiDa) + " điểm\n"
                + "Nộp lúc: " + FormatUtils.dateTime(item.ngayNop) + "\n\n"
                + "Bài làm:\n" + (TextUtils.isEmpty(item.noiDung) ? "(Không có nội dung)" : item.noiDung));
        if (item.diem != null) {
            edtDiem.setText(FormatUtils.heSo(FormatUtils.parseDouble(item.diem)));
        }
        edtNhanXet.setText(item.nhanXet);
        tilDiem.setHint("Điểm (0 – " + FormatUtils.heSo(diemToiDa) + ") *");

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Chấm điểm • " + (TextUtils.isEmpty(item.hoTen) ? "Học viên" : item.hoTen))
                .setView(view)
                .setPositiveButton("Lưu điểm", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            final boolean[] submitting = {false};
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
                if (submitting[0]) return;
                tilDiem.setError(null);
                tilNhanXet.setError(null);
                tvError.setVisibility(View.GONE);

                String diemRaw = text(edtDiem);
                String nhanXet = text(edtNhanXet);
                boolean valid = true;
                double diem = 0;
                if (diemRaw.isEmpty()) {
                    tilDiem.setError("Nhập điểm bài làm");
                    valid = false;
                } else {
                    try {
                        diem = Double.parseDouble(diemRaw.replace(',', '.'));
                        if (!Double.isFinite(diem) || diem < 0 || diem > 10) {
                            tilDiem.setError("Điểm bài làm phải từ 0 đến 10");
                            valid = false;
                        } else if (diem > diemToiDa + 1e-9) {
                            tilDiem.setError("Điểm không được vượt quá điểm tối đa ("
                                    + FormatUtils.heSo(diemToiDa) + ")");
                            valid = false;
                        } else {
                            diem = Math.round(diem * 100) / 100.0;
                        }
                    } catch (NumberFormatException e) {
                        tilDiem.setError("Điểm bài làm phải là số từ 0 đến 10");
                        valid = false;
                    }
                }
                if (nhanXet.length() > 500) {
                    tilNhanXet.setError("Nhận xét tối đa 500 ký tự");
                    valid = false;
                }
                if (!valid) return;

                final double finalDiem = diem;
                if (item.daCham()) {
                    new AlertDialog.Builder(AssignmentGradingActivity.this)
                            .setTitle("Cập nhật điểm đã chấm")
                            .setMessage("Bài làm của " + studentLabel + " đã được chấm "
                                    + FormatUtils.heSo(FormatUtils.parseDouble(item.diem))
                                    + " điểm.\nCập nhật thành " + FormatUtils.heSo(finalDiem)
                                    + " điểm? Học viên sẽ thấy điểm và nhận xét mới ngay.")
                            .setPositiveButton("Cập nhật", (d2, w2) -> submitGrade(
                                    dialog, item, finalDiem, nhanXet, tvError, submitting))
                            .setNegativeButton("Hủy", null)
                            .show();
                } else {
                    submitGrade(dialog, item, finalDiem, nhanXet, tvError, submitting);
                }
            });
        });
        dialog.show();
    }

    private void submitGrade(AlertDialog dialog, AssignmentSubmission item, double diem,
                             String nhanXet, TextView tvError, boolean[] submitting) {
        if (submitting[0]) return;
        submitting[0] = true;
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
        Map<String, Object> body = new HashMap<>();
        body.put("diem", diem);
        body.put("nhan_xet", nhanXet);
        ApiClient.getService().gradeSubmission(item.baiLamId, body).enqueue(new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                submitting[0] = false;
                if (isFinishing() || isDestroyed()) return;
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                if (response.isSuccessful()) {
                    dialog.dismiss();
                    Toast.makeText(AssignmentGradingActivity.this,
                            "Đã lưu điểm cho " + (TextUtils.isEmpty(item.hoTen) ? "học viên" : item.hoTen),
                            Toast.LENGTH_SHORT).show();
                    Log.d(TAG, "Chấm bài làm #" + item.baiLamId + " điểm " + diem);
                    load();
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
    }

    private void showDialogError(TextView tvError, String message) {
        tvError.setText(message);
        tvError.setVisibility(View.VISIBLE);
    }

    private void showError(String message) {
        tvInfo.setText("Lỗi tải dữ liệu bài tập");
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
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
