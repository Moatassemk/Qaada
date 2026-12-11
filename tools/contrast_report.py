"""Prints WCAG contrast ratios for Qaada's declared colour pairs.

The same pairs are asserted in test/contrast_test.dart. Update both files
together when a token changes, then paste the new numbers into
docs/design_spec.md.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Pair:
    foreground: str
    background: str
    label: str
    minimum: float = 4.5


PAIRS = [
    Pair("#1B2433", "#FFF4E0", "onSurface / surface"),
    Pair("#5B5346", "#FFF4E0", "onSurfaceMuted / surface"),
    Pair("#1B2433", "#FFFCF5", "onSurface / surfaceRaised"),
    Pair("#1F5FA8", "#FFF4E0", "primary / surface (text)"),
    Pair("#0D2F5C", "#FFF4E0", "primaryDeep / surface"),
    Pair("#C51F38", "#FFF4E0", "danger / surface (text)"),
    Pair("#1E7A45", "#FFF4E0", "success / surface (text)"),
    Pair("#FFFFFF", "#1F5FA8", "onPrimary / primary"),
    Pair("#FFFFFF", "#0D2F5C", "onPrimaryDeep / primaryDeep"),
    Pair("#1B2433", "#F2B134", "onAccentGold / accentGold"),
    Pair("#FFFFFF", "#C51F38", "onDanger / danger"),
    Pair("#FFFFFF", "#1E7A45", "onSuccess / success"),
    Pair("#FFFFFF", "#1A4F90", "onTeam / team 1"),
    Pair("#FFFFFF", "#9B1A2D", "onTeam / team 2"),
    Pair("#FFFFFF", "#176638", "onTeam / team 3"),
    Pair("#FFFFFF", "#804A00", "onTeam / team 4"),
    Pair("#FFFFFF", "#0D2F5C", "onCardTaboo / cardTaboo"),
    Pair("#FFFFFF", "#C51F38", "onCardCharades / cardCharades"),
]


def channel(value: int) -> float:
    value = value / 255
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def luminance(hex_color: str) -> float:
    value = hex_color.lstrip("#")
    r, g, b = (int(value[i : i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def ratio(a: str, b: str) -> float:
    high, low = sorted((luminance(a), luminance(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


if __name__ == "__main__":
    print("| Pair | Ratio | Minimum | Result |")
    print("| --- | --- | --- | --- |")
    failures = 0
    for pair in PAIRS:
        value = ratio(pair.foreground, pair.background)
        result = "pass" if value >= pair.minimum else "FAIL"
        failures += value < pair.minimum
        print(
            f"| {pair.label} | {value:.2f}:1 | {pair.minimum:.1f}:1 | {result} |"
        )
    print(f"\n{failures} failure(s)")
