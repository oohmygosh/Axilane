package com.example.carwithin.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

private fun type(size: Int, line: Int, weight: FontWeight = FontWeight.Normal) =
    TextStyle(fontFamily = FontFamily.SansSerif, fontWeight = weight,
        fontSize = size.sp, lineHeight = line.sp)

val Typography = Typography(
    headlineLarge = type(32, 38, FontWeight.Bold),
    headlineMedium = type(28, 34, FontWeight.SemiBold),
    headlineSmall = type(26, 32, FontWeight.Bold),
    titleLarge = type(22, 28, FontWeight.SemiBold),
    titleMedium = type(17, 24, FontWeight.SemiBold),
    titleSmall = type(15, 20, FontWeight.Medium),
    bodyLarge = type(17, 24),
    bodyMedium = type(16, 23),
    bodySmall = type(13, 19),
    labelLarge = type(16, 22, FontWeight.SemiBold),
    labelMedium = type(13, 18, FontWeight.SemiBold),
    labelSmall = type(11, 16, FontWeight.Medium),
)
