package com.company.smartpos.terminal;

import java.util.HashMap;
import java.util.Map;
import java.util.Random;
import java.util.UUID;

public class RefundService {

    private static final int PROCESSING_DELAY_MS = 2500;
    // Estornos têm taxa de aprovação maior — sem TIMEOUT pois é operação local.
    private static final int APPROVAL_THRESHOLD = 7;

    private final Random random = new Random();

    public Map<String, Object> refund(Map<String, Object> args) {
        simulateProcessing();
        String outcome = random.nextInt(10) < APPROVAL_THRESHOLD ? "APPROVED" : "DECLINED";
        return buildResult(outcome);
    }

    private Map<String, Object> buildResult(String outcome) {
        Map<String, Object> result = new HashMap<>();
        if (outcome.equals("APPROVED")) {
            result.put("status", "APPROVED");
            result.put("refundAuthCode", generateRefundCode());
            result.put("message", "Estorno aprovado");
        } else {
            result.put("status", "DECLINED");
            result.put("message", "Estorno recusado pelo emissor");
        }
        return result;
    }

    private void simulateProcessing() {
        try {
            Thread.sleep(PROCESSING_DELAY_MS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    private String generateRefundCode() {
        return "R" + UUID.randomUUID().toString().replace("-", "").substring(0, 5).toUpperCase();
    }
}
