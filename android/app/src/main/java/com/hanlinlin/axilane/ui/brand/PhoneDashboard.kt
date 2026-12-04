package com.hanlinlin.axilane.ui.brand

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.hanlinlin.axilane.ProjectionState
import com.hanlinlin.axilane.ui.theme.PulseDesign

/** Native rendering of the iPhone connection-card information hierarchy. */
@Composable
internal fun PhoneDashboard(
    state: ProjectionState,
    onConnectionSettings: () -> Unit,
    onStartOrStopOutput: () -> Unit,
    preview: @Composable () -> Unit,
) {
    Group("本机车联") { preview() }
    Group("连接与输出") {
        Setting(Icons.Outlined.Settings, Instrument, "连接设置", onClick = onConnectionSettings)
        if (state.model.isInstrument) Column(Modifier.padding(16.dp)) {
            Button(onClick = onStartOrStopOutput,
                enabled = state.outputRunning || (state.connected && state.carLifeRunning),
                modifier = Modifier.fillMaxWidth().heightIn(min = PulseDesign.controlHeight.dp),
                shape = RoundedCornerShape(16.dp)) {
                Text(if (state.outputRunning) "停止仪表投屏" else "启动仪表投屏")
            }
        }
    }
}
