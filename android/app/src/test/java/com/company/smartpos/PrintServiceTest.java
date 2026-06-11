package com.company.smartpos;

import com.company.smartpos.terminal.PrintService;
import org.junit.Before;
import org.junit.Test;

import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.Assert.*;

public class PrintServiceTest {

    private PrintService service;

    @Before
    public void setUp() {
        service = new PrintService();
    }

    @Test
    public void print_validPayload_returnsOk() {
        Map<String, Object> payload = buildPayload("order-1",
                Arrays.asList("Mini POS - Recibo", "Total: R$ 26,40"));

        Map<String, Object> result = service.print(payload);

        assertEquals("OK", result.get("status"));
    }

    @Test
    public void print_missingLines_returnsError() {
        Map<String, Object> payload = new HashMap<>();
        payload.put("orderId", "order-1");

        Map<String, Object> result = service.print(payload);

        assertEquals("ERROR", result.get("status"));
        assertNotNull(result.get("message"));
    }

    private Map<String, Object> buildPayload(String orderId, List<String> lines) {
        Map<String, Object> payload = new HashMap<>();
        payload.put("orderId", orderId);
        payload.put("lines", lines);
        return payload;
    }
}
