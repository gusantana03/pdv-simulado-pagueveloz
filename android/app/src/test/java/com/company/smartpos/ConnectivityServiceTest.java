package com.company.smartpos;

import com.company.smartpos.terminal.ConnectivityService;
import org.junit.Test;

import java.util.Map;

import static org.junit.Assert.*;

public class ConnectivityServiceTest {

    @Test
    public void check_simulatedOnline_returnsOnline() {
        ConnectivityService service = new ConnectivityService(true);
        Map<String, Object> result = service.check();
        assertEquals("ONLINE", result.get("network"));
    }

    @Test
    public void check_simulatedOffline_returnsOffline() {
        ConnectivityService service = new ConnectivityService(false);
        Map<String, Object> result = service.check();
        assertEquals("OFFLINE", result.get("network"));
    }
}
