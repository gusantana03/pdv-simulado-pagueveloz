package com.company.smartpos.terminal;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.Map;

public class TerminalChannelHandler implements MethodChannel.MethodCallHandler {

    private final PaymentService paymentService = new PaymentService();
    private final PrintService printService = new PrintService();
    private final RefundService refundService = new RefundService();
    private final ConnectivityService connectivityService;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    public TerminalChannelHandler(Context context) {
        this.connectivityService = new ConnectivityService(context);
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "checkConnectivity":
                try {
                    result.success(connectivityService.check());
                } catch (Exception e) {
                    result.error("INTERNAL_ERROR", e.getMessage(), null);
                }
                break;

            case "requestCardPayment":
                // Executa em background porque simulateTimeout() bloqueia via Thread.sleep.
                // Chamar Thread.sleep na thread principal causa ANR após ~5 s.
                final Map<String, Object> paymentArgs = call.arguments();
                new Thread(() -> {
                    try {
                        final Map<String, Object> paymentResult = paymentService.authorize(paymentArgs);
                        mainHandler.post(() -> result.success(paymentResult));
                    } catch (Exception e) {
                        mainHandler.post(() -> result.error("INTERNAL_ERROR", e.getMessage(), null));
                    }
                }).start();
                break;

            case "printReceipt":
                try {
                    Map<String, Object> printPayload = call.arguments();
                    result.success(printService.print(printPayload));
                } catch (Exception e) {
                    result.error("INTERNAL_ERROR", e.getMessage(), null);
                }
                break;

            case "requestRefund":
                // Background thread pelo mesmo motivo do requestCardPayment: Thread.sleep bloqueia.
                final Map<String, Object> refundArgs = call.arguments();
                new Thread(() -> {
                    try {
                        final Map<String, Object> refundResult = refundService.refund(refundArgs);
                        mainHandler.post(() -> result.success(refundResult));
                    } catch (Exception e) {
                        mainHandler.post(() -> result.error("INTERNAL_ERROR", e.getMessage(), null));
                    }
                }).start();
                break;

            default:
                result.error("METHOD_NOT_FOUND", "Unknown method: " + call.method, null);
        }
    }
}
