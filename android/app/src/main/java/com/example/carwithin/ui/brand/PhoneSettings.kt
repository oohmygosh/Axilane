package com.example.carwithin.ui.brand

import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.example.carwithin.ProjectionState

/** Settings sections mirror the iPhone information hierarchy, not unsupported APIs. */
@Composable
internal fun PhoneConnectionSettings(
    state: ProjectionState,
    idle: Boolean,
    onOutput: () -> Unit,
    onFps: (Int) -> Unit,
    onWifi: () -> Unit,
) {
    Group("连接与输出") {
        Setting(Icons.Outlined.Settings, Instrument, "Wi-Fi 与网络", onClick = onWifi)
        Rule()
        Setting(Icons.Outlined.Share, Instrument, "当前输出", state.model.title, onClick = onOutput)
        Rule()
        Setting(Icons.Outlined.Settings, Graphite, "输出设置", onClick = onOutput)
    }
    Group("CarLife") {
        var expanded by remember { mutableStateOf(false) }
        Setting(Icons.Outlined.Info, Graphite, "画面", "${state.width} × ${state.height}")
        Rule()
        Box {
            Setting(Icons.Outlined.Settings, Graphite, "画面帧率", "${state.fps} FPS",
                enabled = idle) { expanded = true }
            DropdownMenu(expanded, { expanded = false }) {
                listOf(20, 30, 60).forEach { fps ->
                    DropdownMenuItem(text = { Text("$fps FPS") }, onClick = {
                        expanded = false
                        onFps(fps)
                    })
                }
            }
        }
        Text("本机 CarLife 请求帧率；九号 5 寸输出最高 30 FPS，其他仪表使用各自预设。",
            Modifier.padding(16.dp), style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}
