using { /Verse.org/Simulation }

# 秒数を小数点以下 1 桁の文字にする（12.34 → "12.3"）
FormatGameSeconds<internal>(Seconds:float)<transacts>:string =
    Tenths := Round[Seconds * 10.0] or 0
    Whole := Quotient[Tenths, 10] or 0
    Fraction := Mod[Tenths, 10] or 0

    "{Whole}.{Fraction}"
