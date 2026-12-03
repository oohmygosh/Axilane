package com.example.carwithin.ui.brand

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material.icons.outlined.PlayArrow
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.vectorResource
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import com.example.carwithin.R
import com.example.carwithin.ProjectionState
import com.example.carwithin.ui.theme.PulseDesign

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
        Setting(Icons.Outlined.Share, Graphite, "当前输出", state.model.title,
            onClick = onConnectionSettings)
        Rule()
        Setting(ImageVector.vectorResource(R.drawable.ic_output_screen),
            if (state.connected) Instrument else Graphite, "仪表连接", state.connection)
        Rule()
        Setting(Icons.Outlined.Info, Graphite, "投屏状态", state.output)
        Rule()
        Setting(Icons.Outlined.Share, Instrument, "连接设置", onClick = onConnectionSettings)
        Column(Modifier.padding(16.dp)) {
            Button(onClick = onStartOrStopOutput,
                enabled = state.outputRunning || (state.connected && state.carLifeRunning),
                modifier = Modifier.fillMaxWidth().heightIn(min = PulseDesign.controlHeight.dp),
                shape = RoundedCornerShape(16.dp)) {
                Text(if (state.outputRunning) "停止仪表投屏" else "启动仪表投屏")
            }
        }
    }
}
