package com.hanlinlin.axilane.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val Light = lightColorScheme(
    primary = Color(0xFF2458C5), onPrimary = PulseWhite,
    primaryContainer = Color(0xFFE0EAFF), onPrimaryContainer = Color(0xFF123578),
    secondary = Color(0xFF475569), onSecondary = PulseWhite,
    secondaryContainer = PulseSilver, onSecondaryContainer = PulseGraphite,
    tertiary = Color(0xFF006779), onTertiary = PulseWhite,
    background = Color(0xFFF2F4F8), onBackground = PulseGraphite,
    surface = PulseWhite, onSurface = PulseGraphite,
    surfaceVariant = PulseSilver, onSurfaceVariant = Color(0xFF4C5565),
    outline = Color(0xFF737E90), outlineVariant = Color(0xFFD7DDE7),
    error = Color(0xFFB42335), onError = PulseWhite,
    errorContainer = Color(0xFFFFE2E5), onErrorContainer = Color(0xFF861728),
)
private val Dark = darkColorScheme(
    primary = PulseBlue, onPrimary = PulseGraphite,
    primaryContainer = Color(0xFF1B315B), onPrimaryContainer = Color(0xFFDAE6FF),
    secondary = PulseSilver, onSecondary = PulseGraphite,
    secondaryContainer = Color(0xFF282E3B), onSecondaryContainer = PulseSilver,
    tertiary = PulseCyan, onTertiary = PulseGraphite,
    background = PulseGraphite, onBackground = PulseWhite,
    surface = Color(0xFF151923), onSurface = PulseWhite,
    surfaceVariant = Color(0xFF242B38), onSurfaceVariant = Color(0xFFB9C2D3),
    outline = Color(0xFF8995AA), outlineVariant = Color(0xFF30394A),
    error = Color(0xFFFF9BA5), onError = Color(0xFF520B18),
    errorContainer = Color(0xFF481E28), onErrorContainer = Color(0xFFFFDADF),
)

@Composable
fun AxilaneTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = if (isSystemInDarkTheme()) Dark else Light,
        typography = Typography,
        content = content,
    )
}
