using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.Documents;
using Avalonia.Data;
using Avalonia.Diagnostics;
using Avalonia.Controls.Presenters;
using Avalonia.Headless.XUnit;
using Avalonia.Layout;
using Avalonia.Media;
using Avalonia.Media.TextFormatting;
using Avalonia.Threading;
using Avalonia.VisualTree;
using Nikse.SubtitleEdit.Features.Main.MainHelpers;

namespace UITests.Features.Main;

// Reading order of Hebrew text with the fixed physical (left-to-right) layout. Expected visual
// orders follow the Unicode bidi algorithm; the window, panels, templates and alignment must not move.
public partial class OstTableTests
{
    // Characters of the first line in left-to-right screen order.
    private static string VisualOrder(TextLayout layout, string text)
    {
        var placed = new List<(double X, char C)>();
        for (var i = 0; i < text.Length; i++)
        {
            var bounds = layout.HitTestTextRange(i, 1).FirstOrDefault();
            if (bounds.Width <= 0) continue;
            placed.Add((bounds.X + bounds.Width / 2, text[i]));
        }
        return new string(placed.OrderBy(p => p.X).Select(p => p.C).ToArray());
    }

    private static Window ShowInLeftToRightWindow(Control content)
    {
        ContentTextDirection.Register();
        var window = new Window { Content = new StackPanel { Children = { content } }, Width = 700, Height = 200, FlowDirection = FlowDirection.LeftToRight };
        window.Show();
        Dispatcher.UIThread.RunJobs();
        window.UpdateLayout();
        return window;
    }

    [AvaloniaFact]
    public void RightToLeftTextKeepsTrailingPunctuationAfterLatinWordAtTheEndOfTheSentence()
    {
        // Line 163-style grid text: punctuation after a Latin word ends the Hebrew sentence.
        const string text = "נפגש ב־10:30 ליד Starbucks.";
        var block = new TextBlock { Text = text, FlowDirection = FlowDirection.RightToLeft, Width = 500 };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            Assert.True(ContentTextDirection.IsFormatterInstalled);
            var visual = VisualOrder(block.TextLayout, text);
            Assert.StartsWith(".Starbucks", visual);
            Assert.Equal(FlowDirection.RightToLeft, block.FlowDirection);
            Assert.Equal(text, block.Text);

            const string exclaim = "Naruto אמר: Dattebayo!";
            block.Text = exclaim;
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.StartsWith("!Dattebayo", VisualOrder(block.TextLayout, exclaim));
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void TrailingPunctuationStaysLeftToRightInLeftToRightParagraphs()
    {
        // The neutral paragraph end must not pull English sentences right to left.
        const string text = "Open שלום!";
        var block = new TextBlock { Text = text, FlowDirection = FlowDirection.LeftToRight, Width = 500 };
        var window = ShowInLeftToRightWindow(block);
        try { Assert.EndsWith("!", VisualOrder(block.TextLayout, text)); }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void HebrewLabelReadsRightToLeftWithoutMovingOrMirroringTheLayout()
    {
        const string label = "בטל שבירת שורות בכתוביות קצרות מ-";
        var block = new TextBlock { Text = label, TextAlignment = TextAlignment.Right, Width = 500, HorizontalAlignment = HorizontalAlignment.Left };
        var latin = new TextBlock { Text = "Ctrl+Shift+S  C:\\Users\\Test\\file.srt" };
        var window = ShowInLeftToRightWindow(block);
        ((StackPanel)window.Content!).Children.Add(latin);
        Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
        try
        {
            Assert.Equal(FlowDirection.RightToLeft, block.FlowDirection);
            Assert.Equal(TextAlignment.Right, block.TextAlignment);
            Assert.StartsWith("-", VisualOrder(block.TextLayout, label));
            Assert.Equal(FlowDirection.LeftToRight, window.FlowDirection);
            Assert.Equal(FlowDirection.LeftToRight, ((StackPanel)window.Content!).FlowDirection);
            Assert.False(latin.IsSet(Visual.FlowDirectionProperty));
            Assert.Equal(FlowDirection.LeftToRight, latin.FlowDirection);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void StartAlignedHebrewTextStaysOnItsPhysicalSide()
    {
        // Status bar style text: mixed Hebrew/Latin, start aligned in a left-to-right window.
        const string status = "הוסרו 1 שורות מה־OST";
        var block = new TextBlock { Text = status, Width = 500, HorizontalAlignment = HorizontalAlignment.Left };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            Assert.Equal(FlowDirection.RightToLeft, block.FlowDirection);
            Assert.Equal(TextAlignment.Left, block.TextAlignment);
            Assert.True(block.TextLayout.TextLines[0].Start < 1, "Start-aligned text must stay at the left edge.");
            Assert.StartsWith("OST", VisualOrder(block.TextLayout, status));

            block.Text = "Ready";
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.False(block.IsSet(Visual.FlowDirectionProperty));
            Assert.Equal(TextAlignment.Start, block.TextAlignment);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void ExplicitTextDirectionIsNotOverridden()
    {
        var block = new TextBlock { Text = "אתה בטוח?", FlowDirection = FlowDirection.LeftToRight };
        var window = ShowInLeftToRightWindow(block);
        try { Assert.Equal(FlowDirection.LeftToRight, block.FlowDirection); }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void HebrewSearchTextReadsRightToLeftWhileTheTextBoxTemplateKeepsItsLayout()
    {
        var box = new TextBox { Text = "אתה בטוח?", Width = 300, HorizontalAlignment = HorizontalAlignment.Left };
        var window = ShowInLeftToRightWindow(box);
        try
        {
            var presenter = box.GetVisualDescendants().OfType<TextPresenter>().First();
            Assert.Equal(FlowDirection.LeftToRight, box.FlowDirection);
            Assert.Equal(FlowDirection.RightToLeft, presenter.FlowDirection);
            Assert.Equal(TextAlignment.Left, presenter.TextAlignment);
            Assert.StartsWith("?", VisualOrder(presenter.TextLayout, box.Text!));

            const string path = "פתח C:\\Users\\Test\\file.srt?";
            box.Text = path;
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.Contains("C:\\Users\\Test\\file.srt", VisualOrder(presenter.TextLayout, path));
            Assert.StartsWith("?", VisualOrder(presenter.TextLayout, path));

            box.Text = "hello.";
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.Equal(FlowDirection.LeftToRight, presenter.FlowDirection);
            Assert.False(presenter.IsSet(Visual.FlowDirectionProperty));
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void DeleteLineQuestionKeepsNumberOrderAndQuestionMarkAtTheEnd()
    {
        const string question = "למחוק את שורה מספר 163?";
        var block = new TextBlock { Text = question, Width = 500 };
        var window = ShowInLeftToRightWindow(block);
        try { Assert.StartsWith("?163 ", VisualOrder(block.TextLayout, question)); }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void MultiLineRightToLeftCellsResolveEachLineEnd()
    {
        var block = new TextBlock { FlowDirection = FlowDirection.RightToLeft, Width = 500 };
        block.Inlines = new InlineCollection { new Run("ליד Starbucks."), new LineBreak(), new Run("Naruto אמר: Dattebayo!") };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            var lines = block.TextLayout.TextLines;
            Assert.Equal(2, lines.Count);
            const string all = "ליד Starbucks.\nNaruto אמר: Dattebayo!";
            var second = block.TextLayout.HitTestTextRange(all.IndexOf('!'), 1).First();
            var d = block.TextLayout.HitTestTextRange(all.IndexOf('D'), 1).First();
            Assert.True(second.X < d.X, "The exclamation mark must end the second line on its left side.");
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void HebrewLineLengthRowReadsCaptionThenNumbersFromTheRight()
    {
        var language = Nikse.SubtitleEdit.Logic.Config.Se.Language.Main;
        var previous = language.SingleLineLength;
        language.SingleLineLength = "אורך שורה: ";
        var panel = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Left };
        try
        {
            Nikse.SubtitleEdit.Logic.SubtitleTextInfoHelper.FillLineLengthPanel(panel, new List<string> { "שלום עולם", "abc" }, false, 42);
            var window = ShowInLeftToRightWindow(panel);
            try
            {
                var blocks = panel.Children.OfType<TextBlock>().ToList();
                var caption = blocks.First(b => b.Text == "אורך שורה: ");
                var first = blocks.First(b => b.Text != caption.Text && b.Text != "/");
                Assert.Equal(FlowDirection.RightToLeft, panel.FlowDirection);
                Assert.Equal(FlowDirection.LeftToRight, window.FlowDirection);
                var captionLeft = caption.TranslatePoint(new Point(0, 0), window)!.Value.X;
                var firstLeft = first.TranslatePoint(new Point(0, 0), window)!.Value.X;
                var firstRight = first.TranslatePoint(new Point(first.Bounds.Width, 0), window)!.Value.X;
                var captionX = Math.Min(captionLeft, caption.TranslatePoint(new Point(caption.Bounds.Width, 0), window)!.Value.X);
                Assert.True(Math.Max(firstLeft, firstRight) <= captionX + 0.5, "The first line length must be left of the Hebrew caption.");
                Assert.InRange(panel.Bounds.Left, -0.5, 0.5);
            }
            finally { window.Close(); }
        }
        finally { language.SingleLineLength = previous; }
    }

    // --- Review: paragraph end only for right-to-left paragraphs --------------------------------

    private sealed class RecordingFormatter : TextFormatter
    {
        public ITextSource? LastSource;
        public override TextLine? FormatLine(ITextSource textSource, int firstTextSourceIndex, double paragraphWidth,
            TextParagraphProperties paragraphProperties, TextLineBreak? previousLineBreak = null)
        { LastSource = textSource; return null; }
    }

    private sealed class EndOnlySource : ITextSource
    {
        public TextRun? GetTextRun(int textSourceIndex) => new TextEndOfParagraph();
    }

    private static TextParagraphProperties Paragraph(FlowDirection direction) =>
        new GenericTextParagraphProperties(direction, TextAlignment.Start, true, false,
            new GenericTextRunProperties(Typeface.Default, 14), TextWrapping.NoWrap, 0, 0, 0);

    [AvaloniaFact]
    public void NeutralParagraphEndIsOnlyUsedForRightToLeftParagraphs()
    {
        var recorder = new RecordingFormatter();
        var formatter = new ContentTextDirection.NeutralParagraphEndTextFormatter(recorder);
        var source = new EndOnlySource();

        formatter.FormatLine(source, 0, 500, Paragraph(FlowDirection.LeftToRight));
        Assert.Same(source, recorder.LastSource);

        formatter.FormatLine(source, 0, 500, Paragraph(FlowDirection.RightToLeft));
        Assert.NotSame(source, recorder.LastSource);
        var end = recorder.LastSource!.GetTextRun(0);
        Assert.IsAssignableFrom<TextEndOfParagraph>(end);
        Assert.Equal("\u2029", end!.Text.ToString());
    }

    [AvaloniaFact]
    public void EnglishOnlySentenceKeepsItsOrderCaretAndSelection()
    {
        const string text = "Open the file now.";
        var block = new TextBlock { Text = text, Width = 500 };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            var layout = block.TextLayout;
            Assert.Equal(text.Replace(" ", ""), VisualOrder(layout, text).Replace(" ", ""));
            Assert.False(block.IsSet(Visual.FlowDirectionProperty));
            var end = layout.HitTestTextPosition(text.Length);
            var dot = layout.HitTestTextRange(text.Length - 1, 1).First();
            Assert.True(end.X >= dot.Right - 0.5, "The caret after the period must be at the right end.");
            var all = layout.HitTestTextRange(0, text.Length).ToList();
            Assert.Equal(layout.TextLines[0].Width, all.Sum(r => r.Width), 1);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void WrappedRightToLeftTextEndsWithItsPunctuationOnTheLastLine()
    {
        const string text = "נפגש מחר בשעה 10:30 בבוקר ליד בית הקפה Starbucks.";
        var block = new TextBlock { Text = text, FlowDirection = FlowDirection.RightToLeft, TextWrapping = TextWrapping.Wrap, Width = 140 };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            var layout = block.TextLayout;
            Assert.True(layout.TextLines.Count >= 3);
            // Every character is on exactly one line (Avalonia adds one for the paragraph end).
            Assert.InRange(layout.TextLines.Sum(l => l.Length), text.Length, text.Length + 1);
            var dot = layout.HitTestTextRange(text.Length - 1, 1).First();
            var s = layout.HitTestTextRange(text.IndexOf('S'), 1).First();
            Assert.Equal(s.Y, dot.Y, 1);
            Assert.True(dot.X < s.X, "The period must end the last line on its left side.");
            var first = layout.HitTestTextRange(0, 1).First();
            Assert.True(first.Y < dot.Y);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void CaretAndSelectionFollowTheRightToLeftSentence()
    {
        const string text = "ליד Starbucks.";
        var box = new TextBox { Text = text, Width = 300, HorizontalAlignment = HorizontalAlignment.Left };
        var window = ShowInLeftToRightWindow(box);
        try
        {
            var presenter = box.GetVisualDescendants().OfType<TextPresenter>().First();
            var layout = presenter.TextLayout;
            var line = layout.TextLines[0];
            var dot = layout.HitTestTextRange(text.Length - 1, 1).First();
            var start = layout.HitTestTextRange(0, 1).First();

            // Caret at the end sits after the period, at the left end of the sentence.
            var caretEnd = layout.HitTestTextPosition(text.Length);
            Assert.True(caretEnd.X <= dot.X + 0.5, "The end caret must be on the period's left side.");
            // Caret at the start sits on the right of the first Hebrew letter.
            var caretStart = layout.HitTestTextPosition(0);
            Assert.True(caretStart.X >= start.Right - 0.5, "The start caret must be at the right end.");

            // Pointer hit tests map the two ends back to the two ends of the text.
            Assert.Equal(text.Length, layout.HitTestPoint(new Point(line.Start + 0.5, line.Height / 2)).TextPosition);
            Assert.Equal(0, layout.HitTestPoint(new Point(line.Start + line.Width - 0.5, line.Height / 2)).TextPosition);

            // A full selection covers the sentence exactly once, without a gap or an extra cell.
            var rects = layout.HitTestTextRange(0, text.Length).ToList();
            Assert.Equal(line.Width, rects.Sum(r => r.Width), 1);
            var word = layout.HitTestTextRange(text.IndexOf('S'), "Starbucks.".Length).ToList();
            Assert.True(word.Min(r => r.Left) <= dot.Left + 0.5);

            // Keyboard selection through the whole text ends at the last index.
            box.CaretIndex = 0;
            box.SelectionStart = 0;
            box.SelectionEnd = text.Length;
            Dispatcher.UIThread.RunJobs();
            Assert.Equal(text, box.SelectedText);
        }
        finally { window.Close(); }
    }

    // --- Review: alignment is never overwritten -----------------------------------------------

    private sealed class AlignmentSource : System.ComponentModel.INotifyPropertyChanged
    {
        private TextAlignment _alignment;
        public TextAlignment Alignment
        {
            get => _alignment;
            set { _alignment = value; PropertyChanged?.Invoke(this, new System.ComponentModel.PropertyChangedEventArgs(nameof(Alignment))); }
        }
        public event System.ComponentModel.PropertyChangedEventHandler? PropertyChanged;
    }

    private static double InkLeft(TextBlock block, Window window) =>
        block.TranslatePoint(new Point(block.TextLayout.TextLines[0].Start, 0), window)!.Value.X;

    private static double PhysicalLeft(TextBlock block, Window window)
    {
        var line = block.TextLayout.TextLines[0];
        var a = block.TranslatePoint(new Point(line.Start, 0), window)!.Value.X;
        var b = block.TranslatePoint(new Point(line.Start + line.Width, 0), window)!.Value.X;
        return Math.Min(a, b);
    }

    [AvaloniaFact]
    public void RecycledBlockWithDefaultAlignmentStaysOnTheSameSide()
    {
        var block = new TextBlock { Width = 500, HorizontalAlignment = HorizontalAlignment.Left };
        var window = ShowInLeftToRightWindow(block);
        try
        {
            foreach (var text in new[] { "אתה בטוח?", "Are you sure?", "אתה בטוח?" })
            {
                block.Text = text;
                Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
                var hebrew = ContentTextDirection.HasRightToLeftLetter(text);
                Assert.Equal(hebrew, ContentTextDirection.IsManaged(block));
                Assert.Equal(hebrew ? FlowDirection.RightToLeft : FlowDirection.LeftToRight, block.FlowDirection);
                Assert.Equal(hebrew ? TextAlignment.Left : TextAlignment.Start, block.TextAlignment);
                Assert.False(block.GetDiagnostic(TextBlock.TextAlignmentProperty).Priority == BindingPriority.LocalValue);
                Assert.InRange(PhysicalLeft(block, window), -0.5, 1);
            }
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void RecycledBlockKeepsItsAlignmentBindingAndLocalValue()
    {
        var source = new AlignmentSource { Alignment = TextAlignment.Start };
        var bound = new TextBlock { Width = 500, HorizontalAlignment = HorizontalAlignment.Left, DataContext = source };
        bound.Bind(TextBlock.TextAlignmentProperty, new Binding(nameof(AlignmentSource.Alignment)));
        var local = new TextBlock { Width = 500, HorizontalAlignment = HorizontalAlignment.Left, TextAlignment = TextAlignment.Right };
        var window = ShowInLeftToRightWindow(bound);
        ((StackPanel)window.Content!).Children.Add(local);
        Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
        try
        {
            foreach (var text in new[] { "אתה בטוח?", "Are you sure?", "אתה בטוח?" })
            {
                bound.Text = text;
                local.Text = text;
                Dispatcher.UIThread.RunJobs(); window.UpdateLayout();

                // Explicit Start from a binding: the paragraph keeps its direction, so the text does
                // not jump to the other side, and the binding still owns the value.
                Assert.Equal(TextAlignment.Start, bound.TextAlignment);
                Assert.Equal(FlowDirection.LeftToRight, bound.FlowDirection);
                Assert.InRange(PhysicalLeft(bound, window), -0.5, 1);

                // Explicit Right (a physical side): direction follows the text, value untouched.
                Assert.Equal(TextAlignment.Right, local.TextAlignment);
                Assert.Equal(BindingPriority.LocalValue, local.GetDiagnostic(TextBlock.TextAlignmentProperty).Priority);
                Assert.Equal(ContentTextDirection.HasRightToLeftLetter(text) ? FlowDirection.RightToLeft : FlowDirection.LeftToRight, local.FlowDirection);
                var line = local.TextLayout.TextLines[0];
                var right = Math.Max(local.TranslatePoint(new Point(line.Start, 0), window)!.Value.X,
                    local.TranslatePoint(new Point(line.Start + line.Width, 0), window)!.Value.X);
                Assert.InRange(right, 499, 501);
            }

            // The binding is still alive: a source change reaches the element, Hebrew or not.
            source.Alignment = TextAlignment.Right;
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.Equal(TextAlignment.Right, bound.TextAlignment);
            Assert.Equal(FlowDirection.RightToLeft, bound.FlowDirection);
            source.Alignment = TextAlignment.Center;
            Dispatcher.UIThread.RunJobs();
            Assert.Equal(TextAlignment.Center, bound.TextAlignment);
            source.Alignment = TextAlignment.Start;
            Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
            Assert.Equal(TextAlignment.Start, bound.TextAlignment);
            Assert.Equal(FlowDirection.LeftToRight, bound.FlowDirection);
            Assert.InRange(PhysicalLeft(bound, window), -0.5, 1);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void TemplateBoundPresenterAlignmentReturnsAfterEnglishText()
    {
        var box = new TextBox { Width = 300, HorizontalAlignment = HorizontalAlignment.Left, TextAlignment = TextAlignment.Start };
        var window = ShowInLeftToRightWindow(box);
        try
        {
            var presenter = box.GetVisualDescendants().OfType<TextPresenter>().First();
            foreach (var text in new[] { "אתה בטוח?", "hello.", "אתה בטוח?" })
            {
                box.Text = text;
                Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
                var hebrew = ContentTextDirection.HasRightToLeftLetter(text);
                Assert.Equal(hebrew ? TextAlignment.Left : TextAlignment.Start, presenter.TextAlignment);
                Assert.Equal(hebrew ? FlowDirection.RightToLeft : FlowDirection.LeftToRight, presenter.FlowDirection);
            }
            // The TextBox still drives its presenter through the template binding.
            box.TextAlignment = TextAlignment.Center;
            Dispatcher.UIThread.RunJobs();
            Assert.Equal(TextAlignment.Center, presenter.TextAlignment);
        }
        finally { window.Close(); }
    }

    // --- Review: clip fix only in the subtitle grid --------------------------------------------

    [AvaloniaFact]
    public void GridClipModeKeepsTheBeginningOfARightToLeftLineVisible()
    {
        const string text = "לחץ Ctrl+Shift+S כדי לשמור את הקובץ עכשיו.";
        var grid = new TextBlock { Text = text, FlowDirection = FlowDirection.RightToLeft, Width = 150 };
        Nikse.SubtitleEdit.Features.Options.Settings.SubtitleGridTextDisplayModeDisplay.ApplyTo(grid,
            Nikse.SubtitleEdit.Features.Options.Settings.SubtitleGridTextDisplayMode.Clip);
        var window = ShowInLeftToRightWindow(grid);
        try
        {
            Assert.Same(ContentTextDirection.ClipAtEndTrimming.Instance, grid.TextTrimming);
            var line = grid.TextLayout.TextLines[0];
            Assert.True(line.WidthIncludingTrailingWhitespace <= 150.5, "The line must be cut to the cell width.");
            var start = grid.TextLayout.HitTestTextRange(0, 3).First();
            Assert.InRange(start.X, -0.5, 150.5);
            Assert.DoesNotContain('\u2026', VisualOrder(grid.TextLayout, text));
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void GridClipModeLeavesLeftToRightLinesAsBefore()
    {
        const string text = "Press Ctrl+Shift+S to save the file right now.";
        var clip = new TextBlock { Text = text, Width = 150 };
        Nikse.SubtitleEdit.Features.Options.Settings.SubtitleGridTextDisplayModeDisplay.ApplyTo(clip,
            Nikse.SubtitleEdit.Features.Options.Settings.SubtitleGridTextDisplayMode.Clip);
        var plain = new TextBlock { Text = text, Width = 150, TextWrapping = TextWrapping.NoWrap, TextTrimming = TextTrimming.None };
        var window = ShowInLeftToRightWindow(clip);
        ((StackPanel)window.Content!).Children.Add(plain);
        Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
        try
        {
            Assert.Equal(plain.TextLayout.TextLines[0].Length, clip.TextLayout.TextLines[0].Length);
            Assert.Equal(plain.TextLayout.TextLines[0].Width, clip.TextLayout.TextLines[0].Width, 1);
        }
        finally { window.Close(); }
    }

    [AvaloniaFact]
    public void ExplicitTrimmingOutsideTheGridIsNotChanged()
    {
        const string text = "לחץ Ctrl+Shift+S כדי לשמור את הקובץ עכשיו.";
        var none = new TextBlock { Text = text, Width = 150, FlowDirection = FlowDirection.RightToLeft, TextWrapping = TextWrapping.NoWrap, TextTrimming = TextTrimming.None };
        var ellipsis = new TextBlock { Text = text, Width = 150, TextTrimming = TextTrimming.CharacterEllipsis };
        var label = new TextBlock { Text = text, Width = 150, TextWrapping = TextWrapping.NoWrap };
        var window = ShowInLeftToRightWindow(none);
        ((StackPanel)window.Content!).Children.Add(ellipsis);
        ((StackPanel)window.Content!).Children.Add(label);
        Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
        try
        {
            Assert.Same(TextTrimming.None, none.TextTrimming);
            Assert.Equal(FlowDirection.RightToLeft, none.FlowDirection);
            Assert.Same(TextTrimming.CharacterEllipsis, ellipsis.TextTrimming);
            Assert.Same(TextTrimming.None, label.TextTrimming);
            Assert.True(ContentTextDirection.IsManaged(label));
        }
        finally { window.Close(); }
    }
}
