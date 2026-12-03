package com.example.carwithin.ui.brand

import android.animation.ValueAnimator
import android.os.Build
import android.provider.Settings
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathMeasure
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.carwithin.R
import com.example.carwithin.ui.theme.*
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Visual-only startup. Underlying receiver remains mounted and active. */
@Composable
internal fun PulseStartup(content: @Composable () -> Unit) {
    val context = LocalContext.current
    var visible by remember { mutableStateOf(true) }
    val reduced = remember {
        if (Build.VERSION.SDK_INT >= 26) !ValueAnimator.areAnimatorsEnabled()
        else Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    }
    val mark = remember { Animatable(if (reduced) 1f else 0f) }
    val caption = remember { Animatable(if (reduced) 1f else 0f) }
    val trace = remember { Animatable(0f) }
    val progress = remember { Animatable(.18f) }
    val surface = remember { Animatable(1f) }
    LaunchedEffect(Unit) {
        if (reduced) {
            delay(PulseDesign.reducedHoldMs.toLong())
            surface.animateTo(0f, tween(PulseDesign.reducedDismissMs))
        } else {
            coroutineScope {
                launch { trace.snapTo(.95f); trace.animateTo(0f, tween(PulseDesign.traceFadeMs)) }
                launch { progress.animateTo(1f, tween(PulseDesign.traceDrawMs)) }
                launch { delay(PulseDesign.markDelayMs.toLong()); mark.animateTo(1f, tween(PulseDesign.revealMs)) }
                launch { delay(PulseDesign.captionDelayMs.toLong()); caption.animateTo(1f, tween(PulseDesign.revealMs)) }
                launch { delay(PulseDesign.holdMs.toLong()); surface.animateTo(0f, tween(PulseDesign.dismissMs)) }
            }
        }
        visible = false
    }
    Box(Modifier.fillMaxSize()) {
        content()
        if (visible) {
            Box(Modifier.fillMaxSize().graphicsLayer { alpha = surface.value }.background(PulseGraphite)) {
                Box(Modifier.align(Alignment.Center).offset(y = -PulseDesign.centerOffset.dp).size(PulseDesign.markSize.dp)) {
                    Image(painterResource(R.drawable.axilane_mark), null,
                        Modifier.fillMaxSize().graphicsLayer { alpha = mark.value })
                    Canvas(Modifier.fillMaxSize()) {
                        val colors = listOf(PulseBlue, PulseCyan)
                        PulseDesign.contours.forEachIndexed { i, points ->
                            val path = Path()
                            points.forEachIndexed { index, (x, y) ->
                                if (index == 0) path.moveTo(x * size.width / 100f, y * size.height / 100f)
                                else path.lineTo(x * size.width / 100f, y * size.height / 100f)
                            }
                            path.close()
                            val measure = PathMeasure().apply { setPath(path, false) }
                            val partial = Path()
                            measure.getSegment(0f, measure.length * progress.value, partial, true)
                            drawPath(partial, colors[i].copy(alpha = trace.value), style = Stroke(width = 1.dp.toPx()))
                        }
                    }
                    Text("Axilane Android", color = PulseWhite,
                        fontSize = PulseDesign.captionSize.sp, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.align(Alignment.BottomCenter)
                            .wrapContentWidth(unbounded = true)
                            .offset(y = (PulseDesign.captionGap + PulseDesign.captionSize).dp)
                            .graphicsLayer { alpha = caption.value })
                }
            }
        }
    }
}
