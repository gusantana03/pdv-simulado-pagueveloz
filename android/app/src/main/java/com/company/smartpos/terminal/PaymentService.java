package com.company.smartpos.terminal;

import java.util.HashMap;
import java.util.Map;
import java.util.Random;
import java.util.UUID;

public class PaymentService {

    private static final String[] RANDOM_OUTCOMES = {"APPROVED", "DECLINED", "TIMEOUT"};
    private final Random random = new Random();

    public Map<String, Object> authorize(Map<String, Object> args) {
        String forceOutcome = (String) args.get("forceOutcome");
        int timeoutMs = args.containsKey("timeoutMs")
                ? ((Number) args.get("timeoutMs")).intValue()
                : 15000;

        String outcome = resolveOutcome(forceOutcome);
        return buildResult(outcome, timeoutMs);
    }

    private String resolveOutcome(String force) {
        if (force == null || force.equals("RANDOM")) {
            return RANDOM_OUTCOMES[random.nextInt(RANDOM_OUTCOMES.length)];
        }
        return force;
    }

    private static final int PROCESSING_DELAY_MS = 2500;

    private Map<String, Object> buildResult(String outcome, int timeoutMs) {
        Map<String, Object> result = new HashMap<>();
        switch (outcome) {
            case "APPROVED":
                simulateProcessing();
                result.put("status", "APPROVED");
                result.put("authCode", generateAuthCode());
                result.put("message", "Payment approved");
                break;
            case "DECLINED":
                simulateProcessing();
                result.put("status", "DECLINED");
                result.put("message", "Payment declined");
                break;
            case "TIMEOUT":
                simulateTimeout(timeoutMs);
                result.put("status", "TIMEOUT");
                result.put("message", "Payment timed out");
                break;
            default:
                result.put("status", "ERROR");
                result.put("message", "Unknown outcome: " + outcome);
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

    private void simulateTimeout(int timeoutMs) {
        try {
            Thread.sleep(timeoutMs);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    private String generateAuthCode() {
        return UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase();
    }
}
