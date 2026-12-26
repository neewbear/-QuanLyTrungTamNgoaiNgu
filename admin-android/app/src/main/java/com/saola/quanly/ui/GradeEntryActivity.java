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
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.saola.quanly.R;
import com.saola.quanly.adapter.GradeEditAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.BuoiHoc;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.model.DauDiem;
import com.saola.quanly.model.DiemRow;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.ScheduleUtils;
import com.saola.quanly.util.SessionManager;
import com.saola.quanly.util.SubjectUtils;

import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class GradeEntryActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    public static final String EXTRA_LOP_ID = "lop_id";

    private SessionManager session;
    private MaterialAutoCompleteTextView actLop, actDauDiem;
    private TextInputEditText edtSearch;
    private TextView tvInfo, tvEmpty;
    private ProgressBar progressBar;
    private MaterialButton btnSave, btnPublish;
    private GradeEditAdapter adapter;

    private final List<LopHoc> classes = new ArrayList<>();
    private final List<DauDiem> assessments = new ArrayList<>();
    private final List<String> assessmentLabels = new ArrayList<>();
    private LopHoc currentClass;
    private DauDiem currentAssessment;
    private int presetClassId;
    private boolean classEnded;
    private boolean midtermOpen;
    private String midtermOpenLabel = "";
    private boolean lockPublishedForTeacher;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_grade_entry);
        Log.d(TAG, "Mở màn hình nhập điểm");

        User user = session.getUser();
        lockPublishedForTeacher = user != null && "GIAO_VIEN".equals(user.vaiTro);
        presetClassId = getIntent().getIntExtra(EXTRA_LOP_ID, 0);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setNavigationOnClickListener(v -> finish());

        actLop = findViewById(R.id.actLop);
        actDauDiem = findViewById(R.id.actDauDiem);
        edtSearch = findViewById(R.id.edtSearch);
        tvInfo = findViewById(R.id.tvInfo);
        tvEmpty = findViewById(R.id.tvEmpty);
        progressBar = findViewById(R.id.progressBar);
        btnSave = findViewById(R.id.btnSave);
        btnPublish = findViewById(R.id.btnPublish);

        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new GradeEditAdapter();
        recyclerView.setAdapter(adapter);

        edtSearch.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                adapter.filter(s == null ? "" : s.toString());
                updateFilterEmptyState();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        actDauDiem.setOnItemClickListener((parent, view, position, id) -> {
            if (position >= 0 && position < assessments.size()) {
                selectAssessment(position);
            }
        });

        btnSave.setOnClickListener(v -> saveScores());
        btnPublish.setOnClickListener(v -> confirmPublish());
        loadClasses();
    }

    private void loadClasses() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClasses(null).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                progressBar.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    classes.clear();
                    User user = session.getUser();
                    LopHoc presetLocked = null;
                    for (LopHoc lop : response.body()) {
                        if (user != null && "GIAO_VIEN".equals(user.vaiTro)
                                && user.giaoVienId != null && lop.giaoVienId != user.giaoVienId) {
                            continue;
                        }
                        boolean lockedStatus = "SAP_KHAI_GIANG".equals(lop.trangThai)
                                || "HUY".equals(lop.trangThai);
                        if (presetClassId > 0 && lop.id == presetClassId && lockedStatus) {
                            presetLocked = lop;
                        }
                        // Chỉ đưa vào danh sách nhập điểm các lớp đang học / đã kết thúc.
                        if (lockedStatus) continue;
                        classes.add(lop);
                    }
                    if (classes.isEmpty() && presetLocked != null) {
                        classes.add(presetLocked);
                    } else {
                        SubjectUtils.sortClasses(classes);
                    }
                    final List<String> names = new ArrayList<>();
                    for (LopHoc lop : classes) {
                        names.add(classLabel(lop));
                    }
                    actLop.setAdapter(new ArrayAdapter<>(GradeEntryActivity.this,
                            android.R.layout.simple_dropdown_item_1line, names));
                    actLop.setOnItemClickListener((parent, view, position, id) -> {
                        if (position >= 0 && position < classes.size()) {
                            selectClass(classes.get(position), names.get(position));
                        }
                    });
                    if (classes.isEmpty()) {
                        clearAssessmentsAndList();
                        tvEmpty.setText("Chưa có lớp đang học hoặc đã kết thúc để nhập điểm");
                        tvEmpty.setVisibility(View.VISIBLE);
                        tvInfo.setText("Lớp sắp khai giảng hoặc đã hủy chưa thể nhập điểm.");
                        return;
                    }
                    int index = -1;
                    if (presetClassId > 0) {
                        for (int i = 0; i < classes.size(); i++) {
                            if (classes.get(i).id == presetClassId) {
                                index = i;
                                break;
                            }
                        }
                    }
                    if (index < 0) index = pickDefaultClassIndex();
                    selectClass(classes.get(index), names.get(index));
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    private String classLabel(LopHoc lop) {
        return lop.maLop + " • " + (lop.tenKhoaHoc == null ? "--" : lop.tenKhoaHoc)
                + " • " + FormatUtils.statusLabel(lop.trangThai);
    }

    /** Ưu tiên lớp đang học lâu nhất (đã qua buổi 10 + 3 ngày); nếu không có thì lớp đã kết thúc. */
    private int pickDefaultClassIndex() {
        int active = -1;
        String earliest = null;
        for (int i = 0; i < classes.size(); i++) {
            LopHoc lop = classes.get(i);
            if (!"DANG_HOC".equals(lop.trangThai)) continue;
            String kg = lop.khaiGiang == null ? "" : lop.khaiGiang;
            if (active < 0 || kg.compareTo(earliest) < 0) {
                active = i;
                earliest = kg;
            }
        }
        if (active >= 0) return active;
        for (int i = 0; i < classes.size(); i++) {
            if ("DA_KET_THUC".equals(classes.get(i).trangThai)) return i;
        }
        return 0;
    }

    private void selectClass(LopHoc lop, String label) {
        currentClass = lop;
        actLop.setText(label, false);
        classEnded = "DA_KET_THUC".equals(lop.trangThai);
        midtermOpen = false;
        midtermOpenLabel = "";
        loadAssessments();
    }

    private void clearAssessmentsAndList() {
        if (adapter != null) adapter.setData(new ArrayList<>());
        assessments.clear();
        assessmentLabels.clear();
        currentAssessment = null;
        if (actDauDiem != null) {
            actDauDiem.setAdapter(new ArrayAdapter<>(this,
                    android.R.layout.simple_dropdown_item_1line, new ArrayList<String>()));
            actDauDiem.setText("", false);
            actDauDiem.setEnabled(true);
        }
        if (btnSave != null) btnSave.setEnabled(false);
        if (btnPublish != null) btnPublish.setEnabled(false);
        resetStudentSearch();
    }

    private void resetStudentSearch() {
        if (edtSearch == null) return;
        CharSequence text = edtSearch.getText();
        if (text != null && text.length() > 0) edtSearch.setText("");
    }

    private void loadAssessments() {
        if (currentClass == null) return;
        final LopHoc selected = currentClass;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        clearAssessmentsAndList();
        String status = selected.trangThai == null ? "" : selected.trangThai;
        if ("HUY".equals(status) || "SAP_KHAI_GIANG".equals(status)) {
            progressBar.setVisibility(View.GONE);
            classEnded = false;
            midtermOpen = false;
            midtermOpenLabel = "";
            actDauDiem.setEnabled(false);
            String message;
            if ("HUY".equals(status)) {
                message = "Lớp " + selected.maLop + " đã bị hủy — không thể nhập điểm.";
            } else {
                message = "Lớp " + selected.maLop + " sắp khai giảng ("
                        + FormatUtils.date(selected.khaiGiang)
                        + ") — chưa thể nhập điểm.\nChỉ nhập điểm sau khi lớp bắt đầu học.";
            }
            tvEmpty.setText(message);
            tvEmpty.setVisibility(View.VISIBLE);
            tvInfo.setText("Lớp chưa khai giảng hoặc đã hủy nên chưa thể nhập điểm.");
            Log.d(TAG, "Chặn nhập điểm lớp chưa khai giảng/đã hủy " + selected.maLop);
            return;
        }
        ApiClient.getService().getSessions(selected.id).enqueue(new Callback<List<BuoiHoc>>() {
            @Override
            public void onResponse(Call<List<BuoiHoc>> call, Response<List<BuoiHoc>> response) {
                if (selected != currentClass) return;
                applyClassTiming(selected, response.isSuccessful() ? response.body() : null);
                fetchAssessments(selected);
            }

            @Override
            public void onFailure(Call<List<BuoiHoc>> call, Throwable t) {
                if (selected != currentClass) return;
                applyClassTiming(selected, null);
                fetchAssessments(selected);
            }
        });
    }

    private void applyClassTiming(LopHoc selected, List<BuoiHoc> sessions) {
        Date now = ScheduleUtils.now();
        classEnded = ScheduleUtils.isClassEnded(selected, sessions, now);
        Date openAt = ScheduleUtils.midtermOpenDate(sessions);
        midtermOpen = classEnded || (openAt != null && !now.before(openAt));
        midtermOpenLabel = openAt == null ? "" : ScheduleUtils.dateLabel(openAt);
    }

    private void fetchAssessments(final LopHoc selected) {
        if (selected != currentClass) return;
        progressBar.setVisibility(View.VISIBLE);
        ApiClient.getService().getAssessments(selected.khoaHocId)
                .enqueue(new Callback<List<DauDiem>>() {
                    @Override
                    public void onResponse(Call<List<DauDiem>> call, Response<List<DauDiem>> response) {
                        if (selected != currentClass) return;
                        progressBar.setVisibility(View.GONE);
                        if (response.isSuccessful() && response.body() != null) {
                            assessments.clear();
                            assessments.addAll(response.body());
                            assessmentLabels.clear();
                            int defaultIndex = -1;
                            for (int i = 0; i < assessments.size(); i++) {
                                DauDiem d = assessments.get(i);
                                assessmentLabels.add(assessmentLabel(d));
                                if (defaultIndex < 0 && !isAssessmentBlocked(d)) {
                                    defaultIndex = i;
                                }
                            }
                            actDauDiem.setAdapter(new ArrayAdapter<>(GradeEntryActivity.this,
                                    android.R.layout.simple_dropdown_item_1line, assessmentLabels));
                            actDauDiem.setEnabled(true);
                            if (assessments.isEmpty()) {
                                actDauDiem.setEnabled(false);
                                tvEmpty.setText("Khóa học chưa có đầu điểm");
                                tvEmpty.setVisibility(View.VISIBLE);
                                tvInfo.setText("Khóa học chưa có đầu điểm để nhập.");
                                return;
                            }
                            if (defaultIndex < 0) {
                                actDauDiem.setText("", false);
                                tvEmpty.setText(buildNoAssessmentMessage(selected));
                                tvEmpty.setVisibility(View.VISIBLE);
                                tvInfo.setText("Chưa đến thời điểm nhập điểm — chạm vào \"Chọn đầu điểm\" để xem điều kiện từng đầu điểm.");
                                return;
                            }
                            currentAssessment = assessments.get(defaultIndex);
                            actDauDiem.setText(assessmentLabels.get(defaultIndex), false);
                            resetStudentSearch();
                            loadGrades();
                        } else if (response.code() == 401) {
                            session.logout();
                            goLogin();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<DauDiem>> call, Throwable t) {
                        if (selected != currentClass) return;
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private String buildNoAssessmentMessage(LopHoc selected) {
        StringBuilder sb = new StringBuilder();
        sb.append("Lớp ").append(selected.maLop).append(" chưa đến thời điểm nhập điểm.");
        if (!midtermOpen) {
            sb.append("\n• Chuyên cần, Giữa kỳ: mở sau buổi 10 + 3 ngày");
            if (!midtermOpenLabel.isEmpty()) sb.append(" (từ ").append(midtermOpenLabel).append(")");
            sb.append(".");
        }
        if (!classEnded) {
            sb.append("\n• Cuối kỳ: mở sau khi lớp kết thúc.");
        }
        return sb.toString();
    }

    private String assessmentName(DauDiem d) {
        return d == null || d.ten == null ? "" : d.ten.trim();
    }

    private boolean isFinalAssessment(DauDiem d) {
        return "Cuối kỳ".equals(assessmentName(d));
    }

    private boolean isMidtermAssessment(DauDiem d) {
        String ten = assessmentName(d);
        return "Chuyên cần".equals(ten) || "Giữa kỳ".equals(ten);
    }

    private boolean isAssessmentBlocked(DauDiem d) {
        if (d == null || currentClass == null) return true;
        String status = currentClass.trangThai == null ? "" : currentClass.trangThai;
        if ("SAP_KHAI_GIANG".equals(status) || "HUY".equals(status)) return true;
        if (isFinalAssessment(d)) return !classEnded;
        if (isMidtermAssessment(d)) return !(classEnded || midtermOpen);
        return false;
    }

    private String assessmentLabel(DauDiem d) {
        if (!isAssessmentBlocked(d)) return d.label();
        if (isFinalAssessment(d)) return d.label() + " • chờ lớp kết thúc";
        if (isMidtermAssessment(d)) return d.label() + " • chưa đến thời điểm";
        return d.label() + " • chưa thể nhập";
    }

    private void selectAssessment(int position) {
        if (position < 0 || position >= assessments.size()) return;
        DauDiem chosen = assessments.get(position);
        if (isAssessmentBlocked(chosen)) {
            showBlockedAssessmentDialog(chosen);
            if (currentAssessment != null) {
                actDauDiem.setText(assessmentLabel(currentAssessment), false);
            } else {
                actDauDiem.setText("", false);
            }
            return;
        }
        DauDiem previous = currentAssessment;
        currentAssessment = chosen;
        actDauDiem.setText(assessmentLabel(chosen), false);
        if (previous == null || previous.id != chosen.id) {
            resetStudentSearch();
        }
        loadGrades();
    }

    private void showBlockedAssessmentDialog(DauDiem chosen) {
        String title;
        String message;
        if (isFinalAssessment(chosen)) {
            title = "Chưa thể nhập điểm Cuối kỳ";
            message = "Lớp " + currentClass.maLop + " chưa kết thúc nên chưa thể nhập điểm Cuối kỳ.\n"
                    + "Điểm Cuối kỳ chỉ được nhập sau khi lớp kết thúc.";
        } else if (isMidtermAssessment(chosen)) {
            title = "Chưa đến thời điểm nhập điểm " + assessmentName(chosen);
            message = "Lớp " + currentClass.maLop + " chỉ được nhập điểm \""
                    + assessmentName(chosen) + "\" sau buổi 10 + 3 ngày"
                    + (midtermOpenLabel.isEmpty() ? "" : " (từ " + midtermOpenLabel + ")") + ".";
        } else {
            title = "Chưa thể nhập điểm";
            message = "Lớp " + currentClass.maLop + " chưa đủ điều kiện nhập điểm.";
        }
        new AlertDialog.Builder(this)
                .setTitle(title)
                .setMessage(message)
                .setPositiveButton("Đã hiểu", null)
                .show();
    }

    private void loadGrades() {
        if (currentClass == null || currentAssessment == null) return;
        if (isAssessmentBlocked(currentAssessment)) return;
        final int classId = currentClass.id;
        final int assessmentId = currentAssessment.id;
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClassStudents(classId)
                .enqueue(new Callback<List<ClassStudent>>() {
                    @Override
                    public void onResponse(Call<List<ClassStudent>> call,
                                           Response<List<ClassStudent>> response) {
                        if (currentClass == null || currentClass.id != classId
                                || currentAssessment == null || currentAssessment.id != assessmentId) {
                            return;
                        }
                        if (response.isSuccessful() && response.body() != null) {
                            loadExistingGrades(response.body(), assessmentId);
                        } else {
                            progressBar.setVisibility(View.GONE);
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<List<ClassStudent>> call, Throwable t) {
                        if (currentClass == null || currentClass.id != classId) return;
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void loadExistingGrades(List<ClassStudent> students, final int assessmentId) {
        ApiClient.getService().getClassGrades(currentClass.id)
                .enqueue(new Callback<List<DiemRow>>() {
                    @Override
                    public void onResponse(Call<List<DiemRow>> call, Response<List<DiemRow>> response) {
                        if (currentClass == null || currentAssessment == null
                                || currentAssessment.id != assessmentId) {
                            return;
                        }
                        progressBar.setVisibility(View.GONE);
                        Map<Integer, String> scores = new HashMap<>();
                        Map<Integer, Boolean> published = new HashMap<>();
                        if (response.isSuccessful() && response.body() != null) {
                            for (DiemRow row : response.body()) {
                                if (row.dauDiemId == assessmentId) {
                                    if (row.diemSo != null) {
                                        scores.put(row.hocVienId, row.diemSo);
                                    }
                                    published.put(row.hocVienId, row.congBo);
                                }
                            }
                        }
                        List<DiemRow> rows = new ArrayList<>();
                        int publishedCount = 0;
                        int lockedTuitionCount = 0;
                        for (ClassStudent student : students) {
                            DiemRow row = new DiemRow();
                            row.hocVienId = student.hocVienId;
                            row.hoTen = student.hoTen;
                            row.dauDiemId = assessmentId;
                            row.ten = currentAssessment.ten;
                            row.diemSo = scores.get(student.hocVienId);
                            row.congBo = published.getOrDefault(student.hocVienId, false);
                            // Lớp đã khai giảng nhưng học phí chưa đủ: chưa đủ điều kiện nhập điểm.
                            row.biKhoaHocPhi = student.biKhoaHocPhi;
                            row.conNo = student.conNo;
                            row.hocPhi = student.hocPhi;
                            if (row.biKhoaHocPhi) lockedTuitionCount++;
                            row.chiDoc = row.biKhoaHocPhi || (lockPublishedForTeacher && row.congBo);
                            row.input = row.diemSo;
                            if (row.congBo) publishedCount++;
                            rows.add(row);
                        }
                        // Adapter tự sắp xếp tên theo alphabetic tiếng Việt và giữ bộ lọc hiện tại.
                        adapter.setData(rows);
                        if (rows.isEmpty()) {
                            tvEmpty.setText("Lớp chưa có học viên đang học");
                            tvEmpty.setVisibility(View.VISIBLE);
                        } else if (adapter.getVisibleCount() == 0) {
                            tvEmpty.setText("Không tìm thấy học viên phù hợp với từ khóa");
                            tvEmpty.setVisibility(View.VISIBLE);
                        } else {
                            tvEmpty.setVisibility(View.GONE);
                        }
                        boolean anyEditable = false;
                        for (DiemRow row : rows) {
                            if (!row.chiDoc) {
                                anyEditable = true;
                                break;
                            }
                        }
                        btnSave.setEnabled(anyEditable);
                        btnPublish.setEnabled(!rows.isEmpty());
                        tvInfo.setText(currentAssessment.label() + " • " + rows.size() + " học viên"
                                + " • " + publishedCount + " đã công bố"
                                + "\nĐể trống = chưa nhập; điểm 0 là hợp lệ."
                                + (lockPublishedForTeacher
                                ? " Điểm đã công bố không thể sửa (chỉ ADMIN)." : "")
                                + (!classEnded
                                ? "\nChuyên cần/Giữa kỳ mở sau buổi 10 + 3 ngày; Cuối kỳ mở khi lớp kết thúc." : "")
                                + (lockedTuitionCount > 0
                                ? "\n" + lockedTuitionCount + " học viên chưa hoàn tất học phí — chưa đủ điều kiện nhập điểm (thu học phí để mở khóa)."
                                : ""));
                        Log.d(TAG, "Nhập điểm " + currentAssessment.ten + " cho " + rows.size() + " học viên");
                    }

                    @Override
                    public void onFailure(Call<List<DiemRow>> call, Throwable t) {
                        progressBar.setVisibility(View.GONE);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private void updateFilterEmptyState() {
        if (adapter == null || tvEmpty == null) return;
        if (adapter.getTotalCount() == 0) return;
        if (adapter.getVisibleCount() == 0) {
            tvEmpty.setText("Không tìm thấy học viên phù hợp với từ khóa");
            tvEmpty.setVisibility(View.VISIBLE);
        } else {
            tvEmpty.setVisibility(View.GONE);
        }
    }

    private boolean sameScore(String a, String b) {
        boolean emptyA = TextUtils.isEmpty(a);
        boolean emptyB = TextUtils.isEmpty(b);
        if (emptyA && emptyB) return true;
        if (emptyA || emptyB) return false;
        try {
            double va = Double.parseDouble(a.trim().replace(',', '.'));
            double vb = Double.parseDouble(b.trim().replace(',', '.'));
            return Math.abs(va - vb) < 1e-9;
        } catch (NumberFormatException e) {
            return a.trim().equals(b.trim());
        }
    }

    private int pendingBlankCount = 0;

    private void saveScores() {
        if (currentClass == null || currentAssessment == null) return;
        if (isAssessmentBlocked(currentAssessment)) {
            selectAssessment(assessments.indexOf(currentAssessment));
            return;
        }
        List<DiemRow> rows = adapter.getData();
        final List<DiemRow> toSave = new ArrayList<>();
        int enteredEditable = 0;
        int blankCount = 0;
        int publishedChanged = 0;
        for (DiemRow row : rows) {
            if (row.chiDoc) continue;
            String value = row.input == null ? "" : row.input.trim();
            if (TextUtils.isEmpty(value)) {
                blankCount++;
                continue;
            }
            enteredEditable++;
            double score;
            try {
                score = Double.parseDouble(value.replace(',', '.'));
            } catch (NumberFormatException e) {
                Toast.makeText(this, "Điểm của " + row.hoTen + " không phải số", Toast.LENGTH_LONG).show();
                return;
            }
            if (!Double.isFinite(score) || score < 0 || score > 10) {
                Toast.makeText(this, "Điểm của " + row.hoTen + " phải từ 0 đến 10", Toast.LENGTH_LONG).show();
                return;
            }
            if (sameScore(value, row.diemSo)) continue;
            if (row.congBo) publishedChanged++;
            toSave.add(row);
        }
        if (enteredEditable == 0) {
            Toast.makeText(this, "Chưa nhập điểm nào", Toast.LENGTH_SHORT).show();
            return;
        }
        if (toSave.isEmpty()) {
            Toast.makeText(this, "Không có thay đổi để lưu", Toast.LENGTH_SHORT).show();
            return;
        }
        pendingBlankCount = blankCount;
        if (publishedChanged > 0) {
            // Quy tắc: ADMIN vẫn được sửa điểm đã công bố nhưng phải xác nhận vì học viên thấy ngay.
            new AlertDialog.Builder(this)
                    .setTitle("Cập nhật điểm đã công bố")
                    .setMessage("Có " + publishedChanged + " học viên đã được công bố điểm \""
                            + currentAssessment.ten + "\".\n"
                            + "Điểm mới sẽ hiển thị ngay cho học viên trên ứng dụng. Tiếp tục cập nhật?")
                    .setPositiveButton("Cập nhật", (dialog, which) -> doSave(toSave))
                    .setNegativeButton("Hủy", null)
                    .show();
            return;
        }
        doSave(toSave);
    }

    private void doSave(final List<DiemRow> toSave) {
        progressBar.setVisibility(View.VISIBLE);
        btnSave.setEnabled(false);
        btnPublish.setEnabled(false);
        saveAt(toSave, 0, 0);
    }

    private void saveAt(List<DiemRow> rows, int index, int success) {
        if (index >= rows.size()) {
            progressBar.setVisibility(View.GONE);
            btnSave.setEnabled(true);
            btnPublish.setEnabled(true);
            String message = "Đã lưu điểm cho " + success + " học viên"
                    + (pendingBlankCount > 0
                    ? " (còn " + pendingBlankCount + " học viên chưa nhập điểm)"
                    : " (đủ " + rows.size() + " học viên)");
            Toast.makeText(this, message, Toast.LENGTH_LONG).show();
            Log.d(TAG, "Lưu điểm thành công " + success + " dòng");
            loadGrades();
            return;
        }
        DiemRow row = rows.get(index);
        Map<String, Object> body = new HashMap<>();
        body.put("hoc_vien_id", row.hocVienId);
        body.put("lop_id", currentClass.id);
        body.put("dau_diem_id", currentAssessment.id);
        body.put("diem_so", Double.parseDouble(row.input.trim().replace(',', '.')));
        // Giữ nguyên trạng thái công bố khi ADMIN sửa điểm đã công bố.
        body.put("cong_bo", row.congBo);

        ApiClient.getService().saveScore(body).enqueue(new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                if (!response.isSuccessful()) {
                    progressBar.setVisibility(View.GONE);
                    Toast.makeText(GradeEntryActivity.this,
                            ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                    loadGrades();
                    return;
                }
                saveAt(rows, index + 1, success + 1);
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                Toast.makeText(GradeEntryActivity.this,
                        ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                loadGrades();
            }
        });
    }

    private void confirmPublish() {
        if (currentClass == null || currentAssessment == null) return;
        List<DiemRow> rows = adapter.getData();
        int savedCount = 0;
        for (DiemRow row : rows) {
            if (row.diemSo != null && !row.diemSo.trim().isEmpty()) savedCount++;
        }
        if (savedCount == 0) {
            Toast.makeText(this, "Chưa có điểm đã lưu để công bố", Toast.LENGTH_LONG).show();
            return;
        }
        new AlertDialog.Builder(this)
                .setTitle("Công bố điểm")
                .setMessage("Công bố " + savedCount + " điểm \"" + currentAssessment.ten
                        + "\" cho lớp " + currentClass.maLop + "? Học viên sẽ thấy điểm trên app Client."
                        + "\nSau khi công bố, giáo viên không thể sửa điểm (chỉ ADMIN được sửa).")
                .setPositiveButton("Công bố", (dialog, which) -> {
                    Map<String, Object> body = new HashMap<>();
                    body.put("lop_id", currentClass.id);
                    body.put("dau_diem_id", currentAssessment.id);
                    progressBar.setVisibility(View.VISIBLE);
                    btnPublish.setEnabled(false);
                    ApiClient.getService().publishGrades(body).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            progressBar.setVisibility(View.GONE);
                            if (response.isSuccessful()) {
                                Toast.makeText(GradeEntryActivity.this,
                                        "Đã công bố điểm", Toast.LENGTH_SHORT).show();
                                Log.d(TAG, "Công bố điểm lớp " + currentClass.id);
                                loadGrades();
                            } else {
                                btnPublish.setEnabled(true);
                                Toast.makeText(GradeEntryActivity.this,
                                        ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                            }
                        }

                        @Override
                        public void onFailure(Call<Object> call, Throwable t) {
                            progressBar.setVisibility(View.GONE);
                            btnPublish.setEnabled(true);
                            Toast.makeText(GradeEntryActivity.this,
                                    ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                        }
                    });
                })
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void showError(String message) {
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
