package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.User;
import com.saola.quanly.util.SessionManager;

import java.util.HashMap;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ProfileActivity extends AppCompatActivity {
    private SessionManager session;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_profile);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Tài khoản");
        toolbar.setNavigationOnClickListener(v -> finish());

        TextView tvHoTen = findViewById(R.id.tvHoTen);
        TextView tvTenDangNhap = findViewById(R.id.tvTenDangNhap);
        TextView tvVaiTro = findViewById(R.id.tvVaiTro);
        TextView tvEmail = findViewById(R.id.tvEmail);
        TextView tvTrangThai = findViewById(R.id.tvTrangThai);

        User user = session.getUser();
        if (user != null) {
            tvHoTen.setText(user.hoTen == null ? "--" : user.hoTen);
            tvTenDangNhap.setText("@" + (user.tenDangNhap == null ? "--" : user.tenDangNhap));
            tvVaiTro.setText(roleLabel(user.vaiTro));
            tvEmail.setText(user.email == null ? "--" : user.email);
            boolean active = user.trangThai == null || user.trangThai;
            tvTrangThai.setText(active ? "Đang hoạt động" : "Đã khóa");
        }

        MaterialButton btnLogout = findViewById(R.id.btnLogout);
        btnLogout.setOnClickListener(v -> new AlertDialog.Builder(this)
                .setTitle("Đăng xuất")
                .setMessage("Bạn có chắc muốn đăng xuất khỏi ứng dụng?")
                .setPositiveButton("Đăng xuất", (dialog, which) -> {
                    session.logout();
                    goLogin();
                })
                .setNegativeButton("Hủy", null)
                .show());

        MaterialButton btnChangePassword = findViewById(R.id.btnChangePassword);
        btnChangePassword.setOnClickListener(v -> showChangePasswordDialog());
    }

    private void showChangePasswordDialog() {
        View view = LayoutInflater.from(this)
                .inflate(R.layout.dialog_change_password, null, false);
        TextInputLayout tilOld = view.findViewById(R.id.tilOldPassword);
        TextInputLayout tilNew = view.findViewById(R.id.tilNewPassword);
        TextInputLayout tilConfirm = view.findViewById(R.id.tilConfirmPassword);
        TextInputEditText edtOld = view.findViewById(R.id.edtOldPassword);
        TextInputEditText edtNew = view.findViewById(R.id.edtNewPassword);
        TextInputEditText edtConfirm = view.findViewById(R.id.edtConfirmPassword);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Đổi mật khẩu")
                .setView(view)
                .setPositiveButton("Cập nhật", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    tilOld.setError(null);
                    tilNew.setError(null);
                    tilConfirm.setError(null);
                    String oldPassword = text(edtOld);
                    String newPassword = text(edtNew);
                    String confirmPassword = text(edtConfirm);
                    boolean valid = true;
                    if (oldPassword.isEmpty()) {
                        tilOld.setError("Nhập mật khẩu hiện tại");
                        valid = false;
                    }
                    if (newPassword.length() < 8) {
                        tilNew.setError("Mật khẩu mới tối thiểu 8 ký tự");
                        valid = false;
                    } else if (newPassword.equals(oldPassword)) {
                        tilNew.setError("Mật khẩu mới phải khác mật khẩu hiện tại");
                        valid = false;
                    }
                    if (!newPassword.equals(confirmPassword)) {
                        tilConfirm.setError("Mật khẩu nhập lại không khớp");
                        valid = false;
                    }
                    if (!valid) return;

                    Map<String, Object> body = new HashMap<>();
                    body.put("mat_khau_cu", oldPassword);
                    body.put("mat_khau_moi", newPassword);
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                    ApiClient.getService().changePassword(body)
                            .enqueue(new Callback<Object>() {
                                @Override
                                public void onResponse(Call<Object> call, Response<Object> response) {
                                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                    if (response.isSuccessful()) {
                                        dialog.dismiss();
                                        Toast.makeText(ProfileActivity.this,
                                                "Đổi mật khẩu thành công", Toast.LENGTH_LONG).show();
                                    } else if (response.code() == 401) {
                                        tilOld.setError(ApiUtils.errorMessage(response));
                                    } else {
                                        Toast.makeText(ProfileActivity.this,
                                                ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                                    }
                                }

                                @Override
                                public void onFailure(Call<Object> call, Throwable t) {
                                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                                    Toast.makeText(ProfileActivity.this,
                                            ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                                }
                            });
                }));
        dialog.show();
    }

    private String text(TextInputEditText editText) {
        return editText.getText() == null ? "" : editText.getText().toString().trim();
    }

    private String roleLabel(String role) {
        if ("ADMIN".equals(role)) return "Quản trị viên";
        if ("GIAO_VIEN".equals(role)) return "Giáo viên";
        if ("HOC_VIEN".equals(role)) return "Học viên";
        if ("PHU_HUYNH".equals(role)) return "Phụ huynh";
        return role == null ? "--" : role;
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
