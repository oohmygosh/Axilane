package com.example.carwithin.ui.brand

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import com.example.carwithin.InstrumentModel

/** Brand order mirrors iOS; only models backed by Android adapters are selectable. */
internal object OutputGroups {
    val groups = linkedMapOf(
        "九号" to listOf(InstrumentModel.NINEBOT_JPEG, InstrumentModel.NINEBOT_FIVE, InstrumentModel.NINEBOT_SEVEN),
        "台铃" to listOf(InstrumentModel.TAILING),
        "极核" to listOf(InstrumentModel.ZEEHO, InstrumentModel.ZEEHO_AE4I)
    )
}

@Composable
internal fun OutputPicker(current: InstrumentModel, enabled: Boolean, onSelect: (InstrumentModel) -> Unit) {
    var open by remember { mutableStateOf(false) }
    var brand by remember { mutableStateOf<String?>(null) }
    Setting(Icons.Outlined.Share, Graphite, "当前输出", current.title, enabled = enabled) {
        brand = null
        open = true
    }
    if (open) {
        AlertDialog(
            onDismissRequest = { open = false; brand = null },
            title = { Text(brand ?: "选择品牌") },
            text = {
                Column {
                    if (brand == null) {
                        OutputGroups.groups.keys.forEach { name ->
                            TextButton(onClick = { brand = name }, modifier = Modifier.fillMaxWidth()) { Text(name + "  ›") }
                        }
                    } else {
                        OutputGroups.groups[brand].orEmpty().filter { it.profile.isAvailable() }.forEach { model ->
                            TextButton(onClick = {
                                if (enabled) onSelect(model)
                                open = false; brand = null
                            }, enabled = enabled, modifier = Modifier.fillMaxWidth()) {
                                Text(model.title + if (current == model) "  ✓" else "")
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { if (brand != null) brand = null else open = false }) {
                    Text(if (brand != null) "返回品牌" else "取消")
                }
            }
        )
    }
}
