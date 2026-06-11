package com.company.smartpos.terminal;

import android.annotation.SuppressLint;
import android.content.Context;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import java.util.HashMap;
import java.util.Map;

public class ConnectivityService {

    private final Context context;
    private final Boolean simulatedState;

    public ConnectivityService(Context context) {
        this.context = context;
        this.simulatedState = null;
    }

    public ConnectivityService(boolean online) {
        this.context = null;
        this.simulatedState = online;
    }

    public Map<String, Object> check() {
        boolean isOnline = simulatedState != null ? simulatedState : checkNetwork();
        Map<String, Object> result = new HashMap<>();
        result.put("network", isOnline ? "ONLINE" : "OFFLINE");
        return result;
    }

    // Permissão declarada no AndroidManifest.xml; APIs disponíveis desde API 21 (minSdk=24).
    @SuppressLint({"MissingPermission", "NewApi"})
    private boolean checkNetwork() {
        ConnectivityManager cm =
                (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        Network network = cm.getActiveNetwork();
        if (network == null) return false;
        NetworkCapabilities caps = cm.getNetworkCapabilities(network);
        return caps != null && (
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET));
    }
}
