package com.trungtam.quanly.view;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.util.AttributeSet;
import android.view.View;

import androidx.annotation.Nullable;

import com.trungtam.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class SimpleBarChart extends View {
    public static class Bar {
        public final String label;
        public final double value;

        public Bar(String label, double value) {
            this.label = label;
            this.value = value;
        }
    }

    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint textPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final List<Bar> bars = new ArrayList<>();
    private final RectF rect = new RectF();
    private final float density;

    public SimpleBarChart(Context context) {
        this(context, null);
    }

    public SimpleBarChart(Context context, @Nullable AttributeSet attrs) {
        this(context, attrs, 0);
    }

    public SimpleBarChart(Context context, @Nullable AttributeSet attrs, int defStyleAttr) {
        super(context, attrs, defStyleAttr);
        density = getResources().getDisplayMetrics().density;
        textPaint.setColor(Color.parseColor("#4B5563"));
        textPaint.setTextSize(10 * density);
        textPaint.setTextAlign(Paint.Align.CENTER);
    }

    public void setData(List<Bar> data) {
        bars.clear();
        if (data != null) bars.addAll(data);
        invalidate();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float paddingLeft = 12 * density;
        float paddingRight = 12 * density;
        float paddingTop = 22 * density;
        float paddingBottom = 28 * density;
        float chartWidth = getWidth() - paddingLeft - paddingRight;
        float chartHeight = getHeight() - paddingTop - paddingBottom;

        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeWidth(1);
        paint.setColor(Color.parseColor("#E5E7EB"));
        for (int i = 0; i <= 3; i++) {
            float y = paddingTop + chartHeight * i / 3f;
            canvas.drawLine(paddingLeft, y, getWidth() - paddingRight, y, paint);
        }

        if (bars.isEmpty()) {
            textPaint.setTextSize(13 * density);
            textPaint.setColor(Color.parseColor("#9CA3AF"));
            canvas.drawText("Chưa có dữ liệu", getWidth() / 2f, getHeight() / 2f, textPaint);
            return;
        }

        double max = 1;
        for (Bar bar : bars) max = Math.max(max, bar.value);

        float slot = chartWidth / bars.size();
        float barWidth = Math.min(slot * 0.55f, 42 * density);
        float baseY = paddingTop + chartHeight;

        for (int i = 0; i < bars.size(); i++) {
            Bar bar = bars.get(i);
            float centerX = paddingLeft + slot * i + slot / 2f;
            float height = (float) (bar.value / max * chartHeight);
            float left = centerX - barWidth / 2f;
            float top = baseY - height;
            rect.set(left, top, centerX + barWidth / 2f, baseY);

            paint.setStyle(Paint.Style.FILL);
            paint.setColor(Color.parseColor(i % 2 == 0 ? "#1565C0" : "#42A5F5"));
            canvas.drawRoundRect(rect, 6 * density, 6 * density, paint);

            textPaint.setColor(Color.parseColor("#1F2937"));
            textPaint.setTextSize(9 * density);
            canvas.drawText(FormatUtils.shortMoney(bar.value), centerX, top - 4 * density, textPaint);

            textPaint.setColor(Color.parseColor("#6B7280"));
            textPaint.setTextSize(9 * density);
            String label = bar.label == null ? "" : bar.label;
            if (label.length() > 12) label = label.substring(0, 11) + "…";
            canvas.drawText(label, centerX, baseY + 16 * density, textPaint);
        }
    }
}
