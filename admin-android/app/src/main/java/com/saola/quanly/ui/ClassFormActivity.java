package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.util.Log;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.GiaoVien;
import com.saola.quanly.model.KhoaHoc;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.PhongHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.ClassCodeUtils;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ClassFormActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_ID = "lop_id";

    private SessionManager session;
    private int classId;
    private boolean editing;

    private TextInputLayout tilMa, tilKhoaHoc, tilGiaoVien, tilPhong, tilSiSo, tilHeSoKho,
            tilKhaiGiang, tilBeGiang, tilThu1, tilGio1, tilKet1, tilThu2, tilGio2, tilKet2;
    private TextInputEditText edtMa, edtSiSo, edtHeSoKho, edtKhaiGiang, edtBeGiang,
            edtGio1, edtKet1, edtGio2, edtKet2;
    private MaterialAutoCompleteTextView actKhoaHoc, actGiaoVien, actPhong, actThu1, actThu2;
    private MaterialSwitch switchSlot2;
    private View layoutSlot2;
    private TextView tvError;
    private ProgressBar progressBar;
    private MaterialButton btnSave, btnDelete;

    private final List<KhoaHoc> courses = new ArrayList<>();
    private final List<GiaoVien> teachers = new ArrayList<>();
    private final List<PhongHoc> rooms = new ArrayList<>();
    private final List<LopHoc> allClasses = new ArrayList<>();
    private final String[] dayLabels = {"Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7", "Chủ nhật"};
    private boolean classesLoaded;
    private boolean maAutoFilled;
    private boolean settingMa;

    private Integer selectedCourseId;
    private Integer selectedTeacherId;
    private Integer selectedRoomId;
    private int selectedDay1 = 1;
    private int selectedDay2 = 3;

    private boolean refsReady;
    private boolean detailReady;
    private boolean restoredFromState;
    private int refsLoaded;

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
            Toast.makeText(this, "Chỉ ADMIN được tạo hoặc sửa lớp học", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_class_form);
        Log.d(TAG, "Mở form lớp học");

        classId = getIntent().getIntExtra(EXTRA_ID, 0);
        editing = classId > 0;

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle(editing ? "Sửa lớp học" : "Thêm lớp học");
        toolbar.setNavigationOnClickListener(v -> finish());

        tilMa = findViewById(R.id.tilMa);
        tilKhoaHoc = findViewById(R.id.tilKhoaHoc);
        tilGiaoVien = findViewById(R.id.tilGiaoVien);
        tilPhong = findViewById(R.id.tilPhong);
        tilSiSo = findViewById(R.id.tilSiSo);
        tilHeSoKho = findViewById(R.id.tilHeSoKho);
        tilKhaiGiang = findViewById(R.id.tilKhaiGiang);
        tilBeGiang = findViewById(R.id.tilBeGiang);
        tilThu1 = findViewById(R.id.tilThu1);
        tilGio1 = findViewById(R.id.tilGio1);
        tilKet1 = findViewById(R.id.tilKet1);
        tilThu2 = findViewById(R.id.tilThu2);
        tilGio2 = findViewById(R.id.tilGio2);
        tilKet2 = findViewById(R.id.tilKet2);
        edtMa = findViewById(R.id.edtMa);
        edtSiSo = findViewById(R.id.edtSiSo);
        edtHeSoKho = findViewById(R.id.edtHeSoKho);
        edtKhaiGiang = findViewById(R.id.edtKhaiGiang);
        edtBeGiang = findViewById(R.id.edtBeGiang);
        edtGio1 = findViewById(R.id.edtGio1);
        edtKet1 = findViewById(R.id.edtKet1);
        edtGio2 = findViewById(R.id.edtGio2);
        edtKet2 = findViewById(R.id.edtKet2);
        actKhoaHoc = findViewById(R.id.actKhoaHoc);
        actGiaoVien = findViewById(R.id.actGiaoVien);
        actPhong = findViewById(R.id.actPhong);
        actThu1 = findViewById(R.id.actThu1);
        actThu2 = findViewById(R.id.actThu2);
        switchSlot2 = findViewById(R.id.switchSlot2);
        layoutSlot2 = findViewById(R.id.layoutSlot2);
        tvError = findViewById(R.id.tvError);
        progressBar = findViewById(R.id.progressBar);
        btnSave = findViewById(R.id.btnSave);
        btnDelete = findViewById(R.id.btnDelete);

        btnDelete.setVisibility(editing ? View.VISIBLE : View.GONE);
        switchSlot2.setOnCheckedChangeListener((buttonView, checked) ->
                layoutSlot2.setVisibility(checked ? View.VISIBLE : View.GONE));
        btnSave.setOnClickListener(v -> save());
        btnDelete.setOnClickListener(v -> confirmDelete());

        setupDayDropdown(actThu1, true);
        setupDayDropdown(actThu2, false);

        edtMa.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable s) {
                if (!settingMa) maAutoFilled = false;
            }
        });
        edtKhaiGiang.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable s) {
                maybeSuggestCode();
            }
        });

        if (savedInstanceState != null) {
            restoreForm(savedInstanceState);
            restoredFromState = true;
            Log.d(TAG, "Khôi phục dữ liệu form sau khi xoay màn hình");
        } else {
            edtGio1.setText("18:00");
            edtKet1.setText("19:30");
            edtHeSoKho.setText("1");
        }

        loadReferences();
        if (editing) loadDetail();
        else detailReady = true;
    }

    private void setupDayDropdown(MaterialAutoCompleteTextView view, boolean first) {
        view.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, dayLabels));
        view.setText(dayLabels[first ? selectedDay1 - 1 : selectedDay2 - 1], false);
        view.setOnItemClickListener((parent, v, position, id) -> {
            if (first) selectedDay1 = position + 1;
            else selectedDay2 = position + 1;
        });
    }

    private void loadReferences() {
        ApiClient.getService().getCourses().enqueue(new Callback<List<KhoaHoc>>() {
            @Override
            public void onResponse(Call<List<KhoaHoc>> call, Response<List<KhoaHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    courses.clear();
                    courses.addAll(response.body());
                    List<String> names = new ArrayList<>();
                    for (KhoaHoc k : courses) names.add(k.ten);
                    actKhoaHoc.setAdapter(new ArrayAdapter<>(ClassFormActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actKhoaHoc.setOnItemClickListener((parent, v, position, id) -> {
                        selectedCourseId = courses.get(position).id;
                        tilKhoaHoc.setError(null);
                        maybeSuggestCode();
                    });
                }
                refLoaded();
            }

            @Override
            public void onFailure(Call<List<KhoaHoc>> call, Throwable t) {
                refLoaded();
            }
        });

        ApiClient.getService().getTeachers().enqueue(new Callback<List<GiaoVien>>() {
            @Override
            public void onResponse(Call<List<GiaoVien>> call, Response<List<GiaoVien>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    teachers.clear();
                    teachers.addAll(response.body());
                    List<String> names = new ArrayList<>();
                    for (GiaoVien g : teachers) names.add(teacherLabel(g));
                    actGiaoVien.setAdapter(new ArrayAdapter<>(ClassFormActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actGiaoVien.setOnItemClickListener((parent, v, position, id) -> {
                        selectedTeacherId = teachers.get(position).id;
                        tilGiaoVien.setError(null);
                    });
                }
                refLoaded();
            }

            @Override
            public void onFailure(Call<List<GiaoVien>> call, Throwable t) {
                refLoaded();
            }
        });

        ApiClient.getService().getRooms().enqueue(new Callback<List<PhongHoc>>() {
            @Override
            public void onResponse(Call<List<PhongHoc>> call, Response<List<PhongHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    rooms.clear();
                    rooms.addAll(response.body());
                    List<String> names = new ArrayList<>();
                    for (PhongHoc p : rooms) names.add(p.tenPhong + " (" + p.sucChua + " chỗ)");
                    actPhong.setAdapter(new ArrayAdapter<>(ClassFormActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actPhong.setOnItemClickListener((parent, v, position, id) -> {
                        selectedRoomId = rooms.get(position).id;
                        tilPhong.setError(null);
                    });
                }
                refLoaded();
            }

            @Override
            public void onFailure(Call<List<PhongHoc>> call, Throwable t) {
                refLoaded();
            }
        });

        ApiClient.getService().getClasses(null).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    allClasses.clear();
                    allClasses.addAll(response.body());
                    classesLoaded = true;
                    maybeSuggestCode();
                }
                refLoaded();
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                refLoaded();
            }
        });
    }

    /** Goi y ma lop theo khóa học + ngày khai giảng khi thêm lớp mới (không ghi đè mã admin tự nhập). */
    private void maybeSuggestCode() {
        if (editing || !classesLoaded || selectedCourseId == null) return;
        String current = text(edtMa);
        if (!current.isEmpty() && !maAutoFilled) return;
        KhoaHoc course = findCourse(selectedCourseId);
        if (course == null) return;
        String khaiGiang = text(edtKhaiGiang);
        if (!isDate(khaiGiang)) return;
        String prefix = ClassCodeUtils.prefixForSubject(course.tenMon);
        int level = ClassCodeUtils.levelOfCourse(courses, course.id);
        String suggestion = ClassCodeUtils.suggestNext(prefix, level, khaiGiang, allClasses);
        if (suggestion == null) return;
        if (suggestion.equals(current)) {
            maAutoFilled = true;
            return;
        }
        settingMa = true;
        edtMa.setText(suggestion);
        settingMa = false;
        maAutoFilled = true;
        tilMa.setError(null);
    }

    private KhoaHoc findCourse(int id) {
        for (KhoaHoc k : courses) {
            if (k.id == id) return k;
        }
        return null;
    }

    private void refLoaded() {
        refsLoaded++;
        if (refsLoaded >= 4) {
            refsReady = true;
            applySelections();
        }
    }

    private void loadDetail() {
        progressBar.setVisibility(View.VISIBLE);
        ApiClient.getService().getClassDetail(classId).enqueue(new Callback<LopHoc>() {
            @Override
            public void onResponse(Call<LopHoc> call, Response<LopHoc> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    if (!restoredFromState) {
                        fillDetail(response.body());
                    }
                    detailReady = true;
                    applySelections();
                } else {
                    tvError.setText(ApiUtils.errorMessage(response));
                    tvError.setVisibility(View.VISIBLE);
                }
            }

            @Override
            public void onFailure(Call<LopHoc> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                tvError.setText(ApiUtils.networkMessage(t));
                tvError.setVisibility(View.VISIBLE);
            }
        });
    }

    private String teacherLabel(GiaoVien g) {
        return g.hoTen + (TextUtils.isEmpty(g.trinhDo) ? "" : " • " + g.trinhDo);
    }

    private void fillDetail(LopHoc item) {
        edtMa.setText(item.maLop);
        edtSiSo.setText(String.valueOf(item.siSoToiDa));
        edtHeSoKho.setText(item.heSoKhoText());
        edtKhaiGiang.setText(item.khaiGiang);
        edtBeGiang.setText(item.beGiang);
        selectedCourseId = item.khoaHocId;
        selectedTeacherId = item.giaoVienId;
        selectedRoomId = item.phongId;
        if (item.lich != null && !item.lich.isEmpty()) {
            LopHoc.Lich first = item.lich.get(0);
            selectedDay1 = first.thuTrongTuan;
            edtGio1.setText(FormatUtils.time(first.gioBatDau));
            edtKet1.setText(FormatUtils.time(first.gioKetThuc));
            actThu1.setText(dayLabels[selectedDay1 - 1], false);
            if (item.lich.size() > 1) {
                LopHoc.Lich second = item.lich.get(1);
                selectedDay2 = second.thuTrongTuan;
                edtGio2.setText(FormatUtils.time(second.gioBatDau));
                edtKet2.setText(FormatUtils.time(second.gioKetThuc));
                actThu2.setText(dayLabels[selectedDay2 - 1], false);
                switchSlot2.setChecked(true);
                layoutSlot2.setVisibility(View.VISIBLE);
            }
        }
    }

    private void applySelections() {
        if (!refsReady || !detailReady) return;
        for (KhoaHoc k : courses) {
            if (selectedCourseId != null && k.id == selectedCourseId) {
                actKhoaHoc.setText(k.ten, false);
                break;
            }
        }
        for (GiaoVien g : teachers) {
            if (selectedTeacherId != null && g.id == selectedTeacherId) {
                actGiaoVien.setText(teacherLabel(g), false);
                break;
            }
        }
        for (PhongHoc p : rooms) {
            if (selectedRoomId != null && p.id == selectedRoomId) {
                actPhong.setText(p.tenPhong + " (" + p.sucChua + " chỗ)", false);
                break;
            }
        }
    }

    private void save() {
        tvError.setVisibility(View.GONE);
        clearErrors();

        String ma = text(edtMa);
        String maChuan = ClassCodeUtils.normalize(ma);
        String siSoText = text(edtSiSo);
        String khaiGiang = text(edtKhaiGiang);
        String beGiang = text(edtBeGiang);
        String gio1 = text(edtGio1);
        String ket1 = text(edtKet1);
        String gio2 = text(edtGio2);
        String ket2 = text(edtKet2);

        boolean valid = true;
        if (TextUtils.isEmpty(maChuan)) {
            tilMa.setError("Nhập mã lớp");
            valid = false;
        } else if (!ClassCodeUtils.isValidFormat(maChuan)) {
            tilMa.setError("Mã lớp theo quy ước <MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM>, ví dụ " + ClassCodeUtils.HINT);
            valid = false;
        } else if (selectedCourseId != null) {
            KhoaHoc course = findCourse(selectedCourseId);
            String prefix = course == null ? null : ClassCodeUtils.prefixForSubject(course.tenMon);
            int level = course == null ? 0 : ClassCodeUtils.levelOfCourse(courses, course.id);
            if (prefix == null) {
                tilMa.setError("Môn học chưa được cấu hình mã viết tắt");
                valid = false;
            } else {
                String head = prefix + level + "-";
                String namKG = isDate(khaiGiang) ? khaiGiang.substring(0, 4) : "2026";
                if (!maChuan.startsWith(head)) {
                    tilMa.setError("Mã lớp của khóa \"" + course.ten + "\" phải bắt đầu bằng " + head
                            + " (ví dụ " + head + "01-" + namKG + ")");
                    valid = false;
                } else if (isDate(khaiGiang) && !maChuan.endsWith("-" + khaiGiang.substring(0, 4))) {
                    tilMa.setError("Năm trong mã lớp phải trùng năm khai giảng " + khaiGiang.substring(0, 4));
                    valid = false;
                }
            }
        }
        if (selectedCourseId == null) {
            tilKhoaHoc.setError("Chọn khóa học");
            valid = false;
        }
        if (selectedTeacherId == null) {
            tilGiaoVien.setError("Chọn giáo viên");
            valid = false;
        }
        if (selectedRoomId == null) {
            tilPhong.setError("Chọn phòng học");
            valid = false;
        }
        int siSo = 0;
        try {
            siSo = Integer.parseInt(siSoText);
            if (siSo <= 0) throw new NumberFormatException();
        } catch (NumberFormatException e) {
            tilSiSo.setError("Sĩ số phải là số nguyên > 0");
            valid = false;
        }
        PhongHoc room = selectedRoomId == null ? null : findRoom(selectedRoomId);
        if (room != null && siSo > room.sucChua) {
            tilSiSo.setError("Sĩ số vượt sức chứa phòng " + room.tenPhong
                    + " (" + room.sucChua + " chỗ)");
            valid = false;
        }
        double heSoKho = 1;
        try {
            heSoKho = Double.parseDouble(text(edtHeSoKho).replace(',', '.'));
            if (!Double.isFinite(heSoKho) || heSoKho <= 0 || heSoKho > 3) {
                throw new NumberFormatException();
            }
            heSoKho = Math.round(heSoKho * 100) / 100.0;
        } catch (NumberFormatException e) {
            tilHeSoKho.setError("Hệ số khóa phải là số trong khoảng (0; 3]");
            valid = false;
        }
        if (!isDate(khaiGiang)) {
            tilKhaiGiang.setError("Ngày khai giảng phải có dạng yyyy-MM-dd");
            valid = false;
        }
        if (!isDate(beGiang)) {
            tilBeGiang.setError("Ngày bế giảng phải có dạng yyyy-MM-dd");
            valid = false;
        }
        if (isDate(khaiGiang) && isDate(beGiang) && beGiang.compareTo(khaiGiang) < 0) {
            tilBeGiang.setError("Bế giảng phải sau hoặc bằng khai giảng");
            valid = false;
        }
        if (!isTime(gio1)) {
            tilGio1.setError("Giờ phải có dạng HH:mm");
            valid = false;
        }
        if (!isTime(ket1)) {
            tilKet1.setError("Giờ phải có dạng HH:mm");
            valid = false;
        } else if (isTime(gio1) && ket1.compareTo(gio1) <= 0) {
            tilKet1.setError("Giờ kết thúc phải sau giờ bắt đầu");
            valid = false;
        }
        if (switchSlot2.isChecked()) {
            if (!isTime(gio2)) {
                tilGio2.setError("Giờ phải có dạng HH:mm");
                valid = false;
            }
            if (!isTime(ket2)) {
                tilKet2.setError("Giờ phải có dạng HH:mm");
                valid = false;
            } else if (isTime(gio2) && ket2.compareTo(gio2) <= 0) {
                tilKet2.setError("Giờ kết thúc phải sau giờ bắt đầu");
                valid = false;
            }
            if (selectedDay1 == selectedDay2 && isTime(gio1) && isTime(ket1)
                    && isTime(gio2) && isTime(ket2)
                    && gio2.compareTo(ket1) < 0 && ket2.compareTo(gio1) > 0) {
                tilGio2.setError("Trùng khung giờ với buổi thứ nhất");
                valid = false;
            }
        }
        if (!valid) return;

        List<Map<String, Object>> slots = new ArrayList<>();
        slots.add(slot(selectedDay1, gio1, ket1));
        if (switchSlot2.isChecked()) slots.add(slot(selectedDay2, gio2, ket2));

        Map<String, Object> body = new HashMap<>();
        body.put("khoa_hoc_id", selectedCourseId);
        body.put("ma_lop", maChuan);
        body.put("giao_vien_id", selectedTeacherId);
        body.put("phong_id", selectedRoomId);
        body.put("si_so_toi_da", siSo);
        body.put("he_so_kho", heSoKho);
        body.put("khai_giang", khaiGiang);
        body.put("be_giang", beGiang);
        body.put("lich", slots);

        setLoading(true);
        Callback<Object> callback = new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                setLoading(false);
                if (response.isSuccessful()) {
                    Toast.makeText(ClassFormActivity.this,
                            editing ? "Đã cập nhật lớp học" : "Đã thêm lớp học", Toast.LENGTH_SHORT).show();
                    Log.d(TAG, "Lưu lớp học thành công");
                    setResult(RESULT_OK);
                    finish();
                } else {
                    String message = ApiUtils.errorMessage(response);
                    tvError.setText(message);
                    tvError.setVisibility(View.VISIBLE);
                    if (response.code() == 409) {
                        new AlertDialog.Builder(ClassFormActivity.this)
                                .setTitle("Không thể lưu lịch lớp")
                                .setMessage(message + "\n\nVui lòng chọn khung giờ, giáo viên hoặc phòng học khác.")
                                .setPositiveButton("Đã hiểu", null)
                                .show();
                    } else {
                        Toast.makeText(ClassFormActivity.this, message, Toast.LENGTH_LONG).show();
                    }
                }
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                setLoading(false);
                String message = ApiUtils.networkMessage(t);
                tvError.setText(message);
                tvError.setVisibility(View.VISIBLE);
                Toast.makeText(ClassFormActivity.this, message, Toast.LENGTH_LONG).show();
            }
        };

        if (editing) {
            ApiClient.getService().updateClass(classId, body).enqueue(callback);
        } else {
            ApiClient.getService().createClass(body).enqueue(callback);
        }
    }

    private Map<String, Object> slot(int day, String start, String end) {
        Map<String, Object> map = new HashMap<>();
        map.put("thu_trong_tuan", day);
        map.put("gio_bat_dau", start);
        map.put("gio_ket_thuc", end);
        return map;
    }

    private void confirmDelete() {
        new AlertDialog.Builder(this)
                .setTitle("Xác nhận xóa")
                .setMessage("Xóa lớp học này? Lớp đã có học viên hoặc buổi học sẽ không xóa được.")
                .setPositiveButton("Xóa", (dialog, which) -> {
                    setLoading(true);
                    ApiClient.getService().deleteClass(classId).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            setLoading(false);
                            if (response.isSuccessful()) {
                                Toast.makeText(ClassFormActivity.this,
                                        "Đã xóa lớp học", Toast.LENGTH_SHORT).show();
                                Log.d(TAG, "Đã xóa lớp " + classId);
                                setResult(RESULT_OK);
                                finish();
                            } else {
                                Toast.makeText(ClassFormActivity.this,
                                        ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                            }
                        }

                        @Override
                        public void onFailure(Call<Object> call, Throwable t) {
                            setLoading(false);
                            Toast.makeText(ClassFormActivity.this,
                                    ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                        }
                    });
                })
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void setLoading(boolean loading) {
        progressBar.setVisibility(loading ? View.VISIBLE : View.GONE);
        btnSave.setEnabled(!loading);
        btnDelete.setEnabled(!loading);
    }

    private void clearErrors() {
        tilMa.setError(null);
        tilKhoaHoc.setError(null);
        tilGiaoVien.setError(null);
        tilPhong.setError(null);
        tilSiSo.setError(null);
        tilHeSoKho.setError(null);
        tilKhaiGiang.setError(null);
        tilBeGiang.setError(null);
        tilGio1.setError(null);
        tilKet1.setError(null);
        tilGio2.setError(null);
        tilKet2.setError(null);
    }

    private boolean isDate(String value) {
        if (value == null || !value.matches("\\d{4}-\\d{2}-\\d{2}")) return false;
        SimpleDateFormat format = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        format.setLenient(false);
        try {
            format.parse(value);
            return true;
        } catch (ParseException e) {
            return false;
        }
    }

    private boolean isTime(String value) {
        return value != null && value.matches("^([01]\\d|2[0-3]):[0-5]\\d$");
    }

    private PhongHoc findRoom(int id) {
        for (PhongHoc room : rooms) {
            if (room.id == id) return room;
        }
        return null;
    }

    private String text(TextInputEditText editText) {
        return editText.getText() == null ? "" : editText.getText().toString().trim();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        outState.putString("ma", text(edtMa));
        outState.putBoolean("ma_auto", maAutoFilled);
        outState.putString("si_so", text(edtSiSo));
        outState.putString("he_so_kho", text(edtHeSoKho));
        outState.putString("khai_giang", text(edtKhaiGiang));
        outState.putString("be_giang", text(edtBeGiang));
        outState.putString("gio1", text(edtGio1));
        outState.putString("ket1", text(edtKet1));
        outState.putString("gio2", text(edtGio2));
        outState.putString("ket2", text(edtKet2));
        outState.putBoolean("slot2", switchSlot2.isChecked());
        outState.putInt("day1", selectedDay1);
        outState.putInt("day2", selectedDay2);
        outState.putInt("course_id", selectedCourseId == null ? 0 : selectedCourseId);
        outState.putInt("teacher_id", selectedTeacherId == null ? 0 : selectedTeacherId);
        outState.putInt("room_id", selectedRoomId == null ? 0 : selectedRoomId);
        Log.d(TAG, "Lưu trạng thái form khi xoay màn hình");
    }

    private void restoreForm(Bundle state) {
        edtMa.setText(state.getString("ma", ""));
        maAutoFilled = state.getBoolean("ma_auto", false);
        edtSiSo.setText(state.getString("si_so", ""));
        edtHeSoKho.setText(state.getString("he_so_kho", "1"));
        edtKhaiGiang.setText(state.getString("khai_giang", ""));
        edtBeGiang.setText(state.getString("be_giang", ""));
        edtGio1.setText(state.getString("gio1", "18:00"));
        edtKet1.setText(state.getString("ket1", "19:30"));
        edtGio2.setText(state.getString("gio2", ""));
        edtKet2.setText(state.getString("ket2", ""));
        switchSlot2.setChecked(state.getBoolean("slot2", false));
        layoutSlot2.setVisibility(state.getBoolean("slot2", false) ? View.VISIBLE : View.GONE);
        selectedDay1 = state.getInt("day1", 1);
        selectedDay2 = state.getInt("day2", 3);
        actThu1.setText(dayLabels[selectedDay1 - 1], false);
        actThu2.setText(dayLabels[selectedDay2 - 1], false);
        int courseId = state.getInt("course_id", 0);
        int teacherId = state.getInt("teacher_id", 0);
        int roomId = state.getInt("room_id", 0);
        selectedCourseId = courseId == 0 ? null : courseId;
        selectedTeacherId = teacherId == 0 ? null : teacherId;
        selectedRoomId = roomId == 0 ? null : roomId;
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
