package com.company.smartpos;

import androidx.annotation.NonNull;
import com.company.smartpos.terminal.TerminalChannelHandler;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {

    private static final String TERMINAL_CHANNEL = "com.company.smartpos/terminal";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                TERMINAL_CHANNEL
        ).setMethodCallHandler(new TerminalChannelHandler(this));
    }
}
