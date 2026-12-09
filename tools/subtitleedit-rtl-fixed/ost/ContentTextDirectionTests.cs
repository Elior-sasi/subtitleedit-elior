using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.Documents;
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

    [AvaloniaFact]
    public void OverflowingRightToLeftLineKeepsItsBeginningVisible()
    {
        // Clip display mode in a narrow window or at a larger UI scale.
        const string text = "לחץ Ctrl+Shift+S כדי לשמור את הקובץ עכשיו.";
        var block = new TextBlock { Text = text, FlowDirection = FlowDirection.RightToLeft, TextWrapping = TextWrapping.NoWrap, TextTrimming = TextTrimming.None, Width = 150 };
        var latin = new TextBlock { Text = "Press Ctrl+Shift+S to save the file right now.", TextWrapping = TextWrapping.NoWrap, Width = 150 };
        var window = ShowInLeftToRightWindow(block);
        ((StackPanel)window.Content!).Children.Add(latin);
        Dispatcher.UIThread.RunJobs(); window.UpdateLayout();
        try
        {
            Assert.NotSame(TextTrimming.None, block.TextTrimming);
            var line = block.TextLayout.TextLines[0];
            Assert.True(line.WidthIncludingTrailingWhitespace <= 150.5, "The line must be cut to the block width.");
            var start = block.TextLayout.HitTestTextRange(0, 3).First();
            Assert.InRange(start.X, -0.5, 150.5);
            Assert.DoesNotContain('\u2026', VisualOrder(block.TextLayout, text));
            Assert.Same(TextTrimming.None, latin.TextTrimming);

            block.FlowDirection = FlowDirection.LeftToRight;
            Dispatcher.UIThread.RunJobs();
            Assert.Same(TextTrimming.None, block.TextTrimming);
        }
        finally { window.Close(); }
    }
}
