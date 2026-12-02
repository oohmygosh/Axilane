package com.example.carwithin.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val Light = lightColorScheme(
    primary = Color(0xFF00665F),
    onPrimary = Color.White,
    primaryContainer = Color(0xFFDDEDE8),
    onPrimaryContainer = Color(0xFF123B37),
    secondary = Color(0xFF48635E),
    onBackground = Color(0xFF151D20),
    background = Color(0xFFEDF2F0),
    surface = Color.White,
    surfaceVariant = Color(0xFFE3EAE7),
    onSurface = Color(0xFF151D20),
    onSurfaceVariant = Color(0xFF455753),
    outlineVariant = Color(0xFFC8D3CF),
)

private val Dark = darkColorScheme(
    primary = Color(0xFF71DFCB),
    onPrimary = Color(0xFF092B28),
    primaryContainer = Color(0xFF203635),
    onPrimaryContainer = Color(0xFFADEFE2),
    secondary = Color(0xFFB0CCC5),
    onBackground = Color(0xFFEFF4F1),
    background = Color(0xFF101718),
    surface = Color(0xFF1B2526),
    surfaceVariant = Color(0xFF263435),
    onSurface = Color(0xFFEFF4F1),
    onSurfaceVariant = Color(0xFFB9C9C4),
    outlineVariant = Color(0xFF384846),
)

@Composable
fun MotoLinkTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = if (isSystemInDarkTheme()) Dark else Light,
        typography = Typography,
        content = content,
    )
}
