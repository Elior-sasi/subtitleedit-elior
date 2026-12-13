"""Display OST membership in both waveform cue footers."""
from pathlib import Path

target = Path('src/ui/Controls/AudioVisualizerControl')
classic_file = target / 'AudioVisualizer.cs'

def patch(path, changes):
    text = path.read_text(encoding='utf-8-sig')
    for before, after in changes:
        if text.count(before) != 1:
            raise RuntimeError(f'OST waveform anchor changed in {path}: {before!r}')
        text = text.replace(before, after)
    path.write_text(text, encoding='utf-8-sig')

# Mark OST membership beside the cue number, without changing subtitle text.
patch(classic_file, [
    ('int Number, long DurationMs, bool FrameMode, bool FrameNumbers, double FrameRate), string> _footerNumberDurationCache',
     'int Number, bool InOst, long DurationMs, bool FrameMode, bool FrameNumbers, double FrameRate), string> _footerNumberDurationCache'),
    ('var key = (paragraph.Number,\n', 'var key = (paragraph.Number,\n                   paragraph.IsInOst,\n'),
    ('label = $"#{paragraph.Number}  {FormatDurationLabel', 'label = $"{GetOstCueNumberLabel(paragraph.Number, paragraph.IsInOst)}  {FormatDurationLabel'),
    ('    private protected string GetCachedNumberAndDurationLabel', '''    private protected static string GetOstCueNumberLabel(int number, bool inOst)
        => inOst ? $"✓ #{number}" : $"#{number}";

    private protected string GetCachedNumberAndDurationLabel'''),
    ('baseLine = $"#{paragraph.Number}";', 'baseLine = GetOstCueNumberLabel(paragraph.Number, paragraph.IsInOst);'),
    ('? $"#{paragraph.Number}"\n', '? GetOstCueNumberLabel(paragraph.Number, paragraph.IsInOst)\n'),
])
patch(target / 'SkiaAudioVisualizer.cs', [
    ('Dictionary<int, string> _numberLabels', 'Dictionary<(int Number, bool InOst), string> _numberLabels'),
    ('GetNumberLabel(p.Number)', 'GetNumberLabel(p.Number, p.IsInOst)'),
    ('GetNumberLabel(int number)', 'GetNumberLabel(int number, bool inOst)'),
    ('_numberLabels.TryGetValue(number,', '_numberLabels.TryGetValue((number, inOst),'),
    ('label = "#" + number.ToString(System.Globalization.CultureInfo.InvariantCulture);\n            _numberLabels[number] = label;',
     'label = GetOstCueNumberLabel(number, inOst);\n            _numberLabels[(number, inOst)] = label;'),
])
