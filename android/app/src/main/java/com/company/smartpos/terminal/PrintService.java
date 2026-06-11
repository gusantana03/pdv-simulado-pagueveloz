package com.company.smartpos.terminal;

import android.util.Log;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class PrintService {

    private static final String TAG = "PrintService";

    public Map<String, Object> print(Map<String, Object> payload) {
        Map<String, Object> result = new HashMap<>();
        try {
            String orderId = (String) payload.get("orderId");
            @SuppressWarnings("unchecked")
            List<String> lines = (List<String>) payload.get("lines");

            String ts = new SimpleDateFormat("dd/MM/yyyy HH:mm:ss", Locale.getDefault()).format(new Date());
            Log.i(TAG, "--- RECEIPT [orderId=" + orderId + "] [ts=" + ts + "] ---");
            for (String line : lines) {
                Log.i(TAG, line);
            }
            Log.i(TAG, "--- END RECEIPT ---");

            result.put("status", "OK");
            result.put("message", "Receipt printed");
        } catch (Exception e) {
            result.put("status", "ERROR");
            result.put("message", e.getMessage());
        }
        return result;
    }
}
