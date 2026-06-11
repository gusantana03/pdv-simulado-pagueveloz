package com.company.smartpos;

import com.company.smartpos.terminal.PaymentService;
import org.junit.Before;
import org.junit.Test;

import java.util.HashMap;
import java.util.Map;

import static org.junit.Assert.*;

public class PaymentServiceTest {

    private PaymentService service;

    @Before
    public void setUp() {
        service = new PaymentService();
    }

    @Test
    public void authorize_approved_returnsApprovedWithAuthCode() {
        Map<String, Object> args = buildArgs("APPROVED", 0);
        Map<String, Object> result = service.authorize(args);

        assertEquals("APPROVED", result.get("status"));
        assertNotNull(result.get("authCode"));
        assertFalse(((String) result.get("authCode")).isEmpty());
    }

    @Test
    public void authorize_declined_returnsDeclined() {
        Map<String, Object> args = buildArgs("DECLINED", 0);
        Map<String, Object> result = service.authorize(args);

        assertEquals("DECLINED", result.get("status"));
        assertNull(result.get("authCode"));
    }

    @Test
    public void authorize_timeout_returnsTimeout() {
        Map<String, Object> args = buildArgs("TIMEOUT", 0);
        Map<String, Object> result = service.authorize(args);

        assertEquals("TIMEOUT", result.get("status"));
    }

    @Test
    public void authorize_random_returnsKnownStatus() {
        Map<String, Object> args = buildArgs("RANDOM", 0);
        Map<String, Object> result = service.authorize(args);

        String status = (String) result.get("status");
        assertTrue(
                status.equals("APPROVED") || status.equals("DECLINED") || status.equals("TIMEOUT")
        );
    }

    @Test
    public void authorize_noForceOutcome_returnsKnownStatus() {
        Map<String, Object> args = new HashMap<>();
        args.put("orderId", "order-1");
        args.put("amountCents", 1000);
        args.put("timeoutMs", 0);

        Map<String, Object> result = service.authorize(args);
        String status = (String) result.get("status");
        assertTrue(
                status.equals("APPROVED") || status.equals("DECLINED") || status.equals("TIMEOUT")
        );
    }

    private Map<String, Object> buildArgs(String forceOutcome, int timeoutMs) {
        Map<String, Object> args = new HashMap<>();
        args.put("orderId", "order-test-1");
        args.put("amountCents", 2640);
        args.put("timeoutMs", timeoutMs);
        args.put("forceOutcome", forceOutcome);
        return args;
    }
}
