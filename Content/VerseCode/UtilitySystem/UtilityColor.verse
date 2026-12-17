using { /Verse.org/Colors }

# From と To のあいだの色を Ratio（0 で From、1 で To）で混ぜる（R / G / B をそれぞれ Lerp する）
LerpColor<public>(From:color, To:color, Ratio:float):color =
    color{R := Lerp(From.R, To.R, Ratio), G := Lerp(From.G, To.G, Ratio), B := Lerp(From.B, To.B, Ratio)}
