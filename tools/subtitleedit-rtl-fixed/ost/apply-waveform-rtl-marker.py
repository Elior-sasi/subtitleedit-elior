"""Add a display-only RTL-control indicator to both native waveform renderers."""
from pathlib import Path
import shutil

source = Path(__file__).resolve().parent
target = Path('src/ui/Controls/AudioVisualizerControl')
shutil.copyfile(source / 'WaveformRtlMarker.cs', target / 'WaveformRtlMarker.cs')
shutil.copyfile(source / 'WaveformRtlMarkerTests.cs', Path('tests/UI/Features/Main/WaveformRtlMarkerTests.cs'))

def patch(path, changes):
    path = Path(path)
    text = path.read_text(encoding='utf-8-sig')
    for before, after in changes:
        if text.count(before) != 1:
            raise RuntimeError(f'RTL marker anchor changed in {path}: {before[:100]!r}')
        text = text.replace(before, after)
    path.write_text(text, encoding='utf-8-sig')

patch('src/ui/Logic/Config/SeWaveform.cs', [
    ('    public bool ShowToolbar { get; set; }', '    public bool CustomRtlMarkerAtBottom { get; set; }\n    public bool ShowToolbar { get; set; }'),
])
patch('src/ui/Features/Options/Settings/SettingsPage.cs', [
    ('            MakeCheckboxSetting(Se.Language.Options.Settings.WaveformUseSkiaRenderer, nameof(_vm.WaveformUseSkiaRenderer)),',
     '            MakeCheckboxSetting(Se.Language.Options.Settings.WaveformUseSkiaRenderer, nameof(_vm.WaveformUseSkiaRenderer)),\n            new SettingsItem("מיקום תגית RTL", () => Nikse.SubtitleEdit.Controls.AudioVisualizerControl.WaveformRtlMarker.CreatePositionSetting()),'),
])

# Beta 14 adds an optional style for the original subtitle track.
classic_file = target / 'AudioVisualizer.cs'
classic_signature = '    private void DrawParagraphText(DrawingContext context, string text, double x, double y'
classic_original = classic_signature + ', bool original = false)' in classic_file.read_text(encoding='utf-8-sig')
classic_style = ', bool original = false' if classic_original else ''

patch(classic_file, [
    ('    internal (List<string> Lines, string Unwrapped, bool RightToLeft) GetPreparedParagraphText(string rawText)', '''    private sealed class CustomWaveformInkBounds
    {
        public Rect Bounds;
    }
    // FormattedText overhangs are relative to TextLine.Start. Per-line embedding
    // controls plus trailing spaces can offset actual ink beyond those metrics.
    // Geometry excludes raster hinting/antialiasing: InkOrigin adds one more DIP\n    // to its existing guard for subpixel clip edges. Cache once per text object;
    // weak keys follow native cache/font invalidation without retaining old text.
    private readonly System.Runtime.CompilerServices.ConditionalWeakTable<FormattedText, CustomWaveformInkBounds> _customWaveformInkBounds = new();
    private Rect GetCustomWaveformInkBounds(FormattedText text)
    {
        return _customWaveformInkBounds.GetValue(text, static value => new CustomWaveformInkBounds
        {
            Bounds = value.BuildGeometry(default)?.Bounds ?? new Rect(0, 0, value.Width, value.Height)
        }).Bounds;
    }

    internal (List<string> Lines, string Unwrapped, bool RightToLeft) GetPreparedParagraphText(string rawText)'''),
    ('        var textBounds = new Rect(currentRegionLeft + 1, contentTop, currentRegionWidth - 3, contentHeight);', '''        var prepared = GetPreparedParagraphText(text);
        var marker = WaveformRtlMarker.HasRtlControls(text) ? GetCachedParagraphText("RTL") : null;
        double captionWidth = 0;
        if (ShowParagraphText)
        {
            if (Se.Settings.Waveform.WaveformUnwrapText) captionWidth = GetCachedParagraphText(prepared.Unwrapped, prepared.RightToLeft).Width;
            else foreach (var line in prepared.Lines) captionWidth = Math.Max(captionWidth, GetCachedParagraphText(line, prepared.RightToLeft).Width);
        }
        var bottom = Se.Settings.Waveform.CustomRtlMarkerAtBottom;
        var layout = WaveformRtlMarker.Layout(currentRegionLeft, currentRegionRight, renderCtx.Width, marker?.Width ?? 0,
            marker != null, bottom, prepared.RightToLeft, captionWidth, bottom ? CustomRtlFooterWidth(paragraph, currentRegionWidth, ref renderCtx) : 0);
        var markerY = bottom && marker != null ? renderCtx.Height - 14 - marker.Height : contentTop + 14;
        var showMarker = layout.ShowMarker && marker != null && markerY >= contentTop && markerY + marker.Height <= renderCtx.Height;
        if (showMarker)
            context.DrawText(marker!, new Point(layout.MarkerLeft, markerY));
        var clipHeight = showMarker && bottom ? Math.Min(contentHeight, markerY - contentTop - 4) : contentHeight;
        var textBounds = new Rect(layout.Left, contentTop, Math.Max(0, layout.Right - layout.Left), Math.Max(0, clipHeight));'''),
    ('                DrawParagraphText(context, text, currentRegionLeft + 3, contentTop + 14);',
     '                DrawParagraphText(context, text, layout.Left, contentTop + 14, rightEdge: layout.Right);'),
    (classic_signature + classic_style + ')',
     classic_signature + classic_style + ', double? rightEdge = null)'),
    ('        var prepared = GetPreparedParagraphText(text);\n        if (Se.Settings.Waveform.WaveformUnwrapText)',
     '        var prepared = GetPreparedParagraphText(text);\n        double Origin(double width) => rightEdge.HasValue ? WaveformRtlMarker.TextOrigin(x, rightEdge.Value, width, prepared.RightToLeft) : x;\n        double InkOrigin(FormattedText value)\n        {\n            if (!rightEdge.HasValue) return x;\n            var ink = GetCustomWaveformInkBounds(value);\n            return WaveformRtlMarker.InkOrigin(x, rightEdge.Value, value.Width, prepared.RightToLeft, ink.Left - 1, ink.Right + 1);\n        }\n        if (Se.Settings.Waveform.WaveformUnwrapText)'),
    ('new Rect(x, y, unwrapped.Width, unwrapped.Height)', 'new Rect(Origin(unwrapped.Width), y, unwrapped.Width, unwrapped.Height)'),
    ('context.DrawText(unwrapped, new Point(x, y));', 'context.DrawText(unwrapped, new Point(InkOrigin(unwrapped), y));'),
    ('blur = context.PushEffect(TextBlurEffect, new Rect(x, y, width, height));', 'blur = context.PushEffect(TextBlurEffect, new Rect(Origin(width), y, width, height));'),
    ('context.DrawText(formattedText, new Point(x, y));', 'context.DrawText(formattedText, new Point(InkOrigin(formattedText), y));'),
    ('    private void DrawParagraphFooter(DrawingContext context, SubtitleLineViewModel paragraph,', '''    private double CustomRtlFooterWidth(SubtitleLineViewModel paragraph, double width, ref RenderContext renderCtx)
    {
        var n = renderCtx.ZoomFactor * renderCtx.SampleRate;
        if (n <= 15) return 0;
        if (Se.Settings.Waveform.WaveformShowNumberAndDuration)
        {
            var number = GetCachedParagraphText($"#{paragraph.Number}");
            if (n <= 51) return number.Width;
            var duration = GetCachedParagraphText(GetCachedNumberAndDurationLabel(paragraph));
            return duration.Width >= width - 4 ? number.Width : duration.Width;
        }
        return n > 99 && Se.Settings.Waveform.WaveformShowCps && paragraph.Duration.TotalMilliseconds > 0
            ? GetCachedParagraphText(GetCachedCpsLabel(ShowOriginalTextInWaveform ? paragraph.OriginalCharactersPerSecond : paragraph.CharactersPerSecond)).Width : 0;
    }

    private void DrawParagraphFooter(DrawingContext context, SubtitleLineViewModel paragraph,'''),
])

patch(target / 'SkiaAudioVisualizer.cs', [
    ('        f.UnwrapText = settings.Waveform.WaveformUnwrapText;', '        f.UnwrapText = settings.Waveform.WaveformUnwrapText;\n        f.CustomRtlMarkerAtBottom = settings.Waveform.CustomRtlMarkerAtBottom;'),
    ('                IsSelected = _selectedInView.Contains(p),', '''                IsSelected = _selectedInView.Contains(p),
                HasRtlControls = WaveformRtlMarker.HasRtlControls(showOriginal ? p.OriginalText : p.Text),'''),
])
# rc5 moved the render-frame data out of the visualizer source.
skia_frame = target / 'SkiaWaveformFrame.cs'
if not skia_frame.is_file():
    skia_frame = target / 'SkiaAudioVisualizer.cs'
patch(skia_frame, [
    ('    public bool UnwrapText;', '    public bool UnwrapText;\n    public bool CustomRtlMarkerAtBottom;'),
    ('    public bool IsSelected;\n    public IReadOnlyList<string> Lines;', '    public bool IsSelected;\n    public bool HasRtlControls;\n    public IReadOnlyList<string> Lines;'),
])


# Keep the original track's explicit color when the upstream overload exists.
skia_file = target / 'SkiaWaveformRenderer.cs'
skia_signature = 'private void DrawParagraphText(SKCanvas canvas, SkiaWaveformFrame f, SkiaParagraph p, float x, float y, byte alpha'
skia_lines_signature = skia_signature.replace('DrawParagraphText(', 'DrawParagraphTextLines(')
skia_original = skia_signature + ', SKColor baseColor)' in skia_file.read_text(encoding='utf-8-sig')
skia_style = ', SKColor baseColor' if skia_original else ''
skia_color_arg = ', baseColor' if skia_original else ''
skia_color = 'baseColor' if skia_original else 'f.TextColor'
skia_color_expression = f'        var color = {skia_color}.WithAlpha((byte)({skia_color}.Alpha * alpha / 255));'
skia_forward_right_edge = [
    ('DrawParagraphText(canvas, f, p, x, y, alpha, f.TextColor);',
     'DrawParagraphText(canvas, f, p, x, y, alpha, f.TextColor, rightEdge);'),
    (skia_signature + skia_style + ')',
     skia_signature + skia_style + ', float? rightEdge = null)'),
] if skia_original else []

# Beta 15+ shapes fallback-font segments in a helper. Carry the cached ink
# accumulator through both callers so every font run contributes its real bounds.
if '    private float ShapeSegments(' in skia_file.read_text(encoding='utf-8-sig'):
    patch(skia_file, [
        ('ShapeSegments(builder, segments, size, false, 0, out var any)',
         'ShapeSegments(builder, segments, size, false, 0, shaped, out var any)'),
        ('ShapeSegments(builder, SplitByTypeface(run.Text), size, run.RightToLeft, x, out var runAny)',
         'ShapeSegments(builder, SplitByTypeface(run.Text), size, run.RightToLeft, x, shaped, out var runAny)'),
        ('private float ShapeSegments(SKTextBlobBuilder builder, List<(string Text, SKTypeface Typeface)> segments, float size, bool rightToLeft, float x, out bool any)',
         'private float ShapeSegments(SKTextBlobBuilder builder, List<(string Text, SKTypeface Typeface)> segments, float size, bool rightToLeft, float x, ShapedText shaped, out bool any)'),
    ])

patch(skia_file, [
    ('        public float Width;\n        public float Baseline;', '        public float Width;\n        public float InkLeft;\n        public float InkRight;\n        public float Baseline;'),
    ('\n        AppendRun(builder, font, result);', '\n        AppendRun(builder, font, result, shaped);'),
    ('\n                AppendRun(builder, font, result);', '\n                AppendRun(builder, font, result, shaped);'),
    ('private static void AppendRun(SKTextBlobBuilder builder, SKFont font, SKShaper.Result result)',
     'private static void AppendRun(SKTextBlobBuilder builder, SKFont font, SKShaper.Result result, ShapedText shaped)'),
    ('''            positions[i] = result.Points[i];
        }
    }
''', '''            positions[i] = result.Points[i];
        }
        // SKTextBlob.Bounds uses conservative font-wide bounds, which can leave a large gap.
        // Measure each shaped glyph once in the cache, using its actual run position and font.
        Span<SKRect> bounds = count <= 256 ? stackalloc SKRect[count] : new SKRect[count];
        font.GetGlyphWidths(glyphs, Span<float>.Empty, bounds);
        for (var i = 0; i < count; i++)
        {
            if (bounds[i].IsEmpty) continue;
            shaped.InkLeft = Math.Min(shaped.InkLeft, positions[i].X + bounds[i].Left);
            shaped.InkRight = Math.Max(shaped.InkRight, positions[i].X + bounds[i].Right);
        }
    }
'''),

    ('''            canvas.Save();
            canvas.ClipRect(SKRect.Create(left + 1, 0, width - 3, f.WorkingTextHeight));
            DrawParagraphText(canvas, f, p, left + 3, TimeLineTextOffset, 255);''', '''            var marker = p.HasRtlControls ? _textCache.Get("RTL", f.FontSize) : null;
            float captionWidth = 0;
            if (f.UnwrapText) captionWidth = _textCache.Get(p.Unwrapped, f.FontSize, p.RightToLeft).Width;
            else foreach (var line in p.Lines) captionWidth = Math.Max(captionWidth, _textCache.Get(line, f.FontSize, p.RightToLeft).Width);
            var layout = WaveformRtlMarker.Layout(left, right, f.Width, marker?.Width ?? 0, marker != null,
                f.CustomRtlMarkerAtBottom, p.RightToLeft, captionWidth, f.CustomRtlMarkerAtBottom ? CustomRtlFooterWidth(f, p, width) : 0);
            var markerY = f.CustomRtlMarkerAtBottom && marker != null ? f.Height - TimeLineTextOffset - marker.Height : TimeLineTextOffset;
            var showMarker = layout.ShowMarker && marker != null && markerY >= 0 && markerY + marker.Height <= f.Height;
            if (showMarker) DrawText(canvas, marker!, (float)layout.MarkerLeft, markerY, f.TextColor);
            var clipHeight = showMarker && f.CustomRtlMarkerAtBottom ? Math.Min(f.WorkingTextHeight, markerY - 4) : f.WorkingTextHeight;
            canvas.Save();
            canvas.ClipRect(SKRect.Create((float)layout.Left, 0, (float)Math.Max(0, layout.Right - layout.Left), Math.Max(0, clipHeight)));
            DrawParagraphText(canvas, f, p, (float)layout.Left, TimeLineTextOffset, 255, (float)layout.Right);'''),
    (skia_signature + ')', skia_signature + ', float? rightEdge = null)'),
    *skia_forward_right_edge,
    ('DrawParagraphTextLines(canvas, f, p, x, y, alpha' + skia_color_arg + ');',
     'DrawParagraphTextLines(canvas, f, p, x, y, alpha' + skia_color_arg + ', rightEdge);'),
    (skia_lines_signature + skia_style + ')',
     skia_lines_signature + skia_style + ', float? rightEdge = null)'),
    (skia_color_expression,
     skia_color_expression + '\n        float Origin(SkiaTextCache.ShapedText value) => rightEdge.HasValue ? (float)WaveformRtlMarker.InkOrigin(x, rightEdge.Value, value.Width, p.RightToLeft, value.InkLeft, value.InkRight) : x;'),
    ('            DrawText(canvas, _textCache.Get(p.Unwrapped, f.FontSize, p.RightToLeft), x, y, color);',
     '            var unwrapped = _textCache.Get(p.Unwrapped, f.FontSize, p.RightToLeft);\n            DrawText(canvas, unwrapped, Origin(unwrapped), y, color);'),
    ('            DrawText(canvas, text, x, y, color);', '            DrawText(canvas, text, Origin(text), y, color);'),
    ('    private void DrawParagraphFooter(SKCanvas canvas, SkiaWaveformFrame f, SkiaParagraph p, float left, float width)', '''    private float CustomRtlFooterWidth(SkiaWaveformFrame f, SkiaParagraph p, float width)
    {
        if (p.NumberAndDurationLabel != null)
        {
            var duration = _textCache.Get(p.NumberAndDurationLabel, f.FontSize);
            return duration.Width >= width - 4 && p.NumberLabel != null ? _textCache.Get(p.NumberLabel, f.FontSize).Width : duration.Width;
        }
        if (p.NumberLabel != null) return _textCache.Get(p.NumberLabel, f.FontSize).Width;
        return p.CpsLabel != null ? _textCache.Get(p.CpsLabel, f.FontSize).Width : 0;
    }

    private void DrawParagraphFooter(SKCanvas canvas, SkiaWaveformFrame f, SkiaParagraph p, float left, float width)'''),
])

# Row changes invalidate the renderer even while playback is paused.
path = Path('src/ui/Features/Main/MainViewModel.cs')
text = path.read_text(encoding='utf-8-sig')
for name in ('FixRightToLeftViaUnicodeControlCharacters', 'RemoveUnicodeControlCharacters'):
    start = text.index(f'    private void {name}()')
    end = text.index('    [RelayCommand]', start)
    method = text[start:end]
    anchor = '        ShowStatus('
    if method.count(anchor) != 1:
        raise RuntimeError(f'RTL command repaint anchor changed: {name}')
    method = method.replace(anchor, '        _updateAudioVisualizer = true;\n        AudioVisualizer?.InvalidateVisual();\n\n' + anchor)
    text = text[:start] + method + text[end:]
path.write_text(text, encoding='utf-8-sig')
