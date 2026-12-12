using System;
using System.Runtime.CompilerServices;
using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.Presenters;
using Avalonia.Data;
using Avalonia.Interactivity;
using Avalonia.Media;
using Avalonia.Media.TextFormatting;
using Avalonia.VisualTree;
using Nikse.SubtitleEdit.Core.Common;

namespace Nikse.SubtitleEdit.Features.Main.MainHelpers;

/// <summary>
/// Reading order for Hebrew text, independent of the fixed physical layout.
/// <para>
/// 1. A text block or text box presenter whose text contains right-to-left letters is laid out as a
/// right-to-left paragraph, so punctuation, numbers and Latin words read in the right order. Only
/// that text element changes direction: windows, panels, button rows and control templates keep
/// theirs, and the text keeps its physical side. Both values are applied at style-trigger priority
/// and removed by disposing them, so a local value or binding on the element always wins and is
/// never overwritten or cleared. Latin-only text, elements with an explicit direction, and elements
/// whose explicit Start/End alignment would move to the other side are left as they are.
/// </para>
/// <para>
/// 2. Avalonia 12 feeds the end of a paragraph to the bidi algorithm as the strong left-to-right
/// letter "a". In a right-to-left paragraph, punctuation after a Latin word at the end of the line
/// ("ליד Starbucks.") was therefore resolved left to right and drawn at the start of the sentence.
/// For right-to-left paragraphs only, the formatter presents that end as a paragraph separator,
/// which is neutral as the Unicode bidi algorithm specifies. Left-to-right paragraphs are formatted
/// by Avalonia unchanged. Text content is never changed.
/// </para>
/// </summary>
internal static class ContentTextDirection
{
    private sealed class State
    {
        public IDisposable? Direction;
        public IDisposable? Alignment;
        public bool Applying;
    }

    private static readonly ConditionalWeakTable<Control, State> States = new();
    private static bool _registered;

    internal static void Register()
    {
        // The formatter lives in Avalonia's service locator, which can be scoped (for example per
        // headless test session), so it is checked on every call; the class handlers are global.
        InstallFormatter();
        if (_registered) return;
        _registered = true;

        TextBlock.TextProperty.Changed.AddClassHandler<TextBlock>((block, _) => Apply(block, block.Text));
        TextPresenter.TextProperty.Changed.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter, presenter.Text));
        // An explicit alignment or direction set later is re-evaluated, never overwritten.
        TextBlock.TextAlignmentProperty.Changed.AddClassHandler<TextBlock>((block, _) => Apply(block, block.Text));
        TextPresenter.TextAlignmentProperty.Changed.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter, presenter.Text));
        // A pinned alignment hides later changes of a lower-priority source (the TextBox's
        // template binding, an inherited value). Re-check pinned descendants when such a source
        // changes, so the source still decides.
        TextBlock.TextAlignmentProperty.Changed.AddClassHandler<Control>((source, _) => ReapplyPinnedDescendants(source));
        Visual.FlowDirectionProperty.Changed.AddClassHandler<TextBlock>((block, _) => Apply(block, block.Text));
        Visual.FlowDirectionProperty.Changed.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter, presenter.Text));
        Control.LoadedEvent.AddClassHandler<TextBlock>((block, _) => Apply(block, block.Text), RoutingStrategies.Direct);
        Control.LoadedEvent.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter, presenter.Text), RoutingStrategies.Direct);
    }

    /// <summary>True when the neutral paragraph end is active for all text layout in this process.</summary>
    internal static bool IsFormatterInstalled => TextFormatter.Current is NeutralParagraphEndTextFormatter;

    internal static bool HasRightToLeftLetter(string? text) =>
        !string.IsNullOrWhiteSpace(text) && LanguageAutoDetect.ContainsRightToLeftLetter(text);

    /// <summary>True while this class supplies the element's direction (test hook).</summary>
    internal static bool IsManaged(Control element) =>
        States.TryGetValue(element, out var state) && state.Direction != null;

    private static void InstallFormatter()
    {
        var current = TextFormatter.Current;
        if (current is NeutralParagraphEndTextFormatter) return;
        // TextFormatter.Current is resolved through Avalonia's service locator, whose registration
        // API is hidden from the reference assemblies. The regression tests assert that the
        // wrapper is active, so an Avalonia change here fails the build instead of passing silently.
        try
        {
            var locator = typeof(AvaloniaLocator).GetProperty("CurrentMutable")?.GetValue(null);
            var helper = locator?.GetType().GetMethod("Bind")?.MakeGenericMethod(typeof(TextFormatter)).Invoke(locator, null);
            helper?.GetType().GetMethod("ToConstant")?.MakeGenericMethod(typeof(TextFormatter))
                .Invoke(helper, new object[] { new NeutralParagraphEndTextFormatter(current) });
        }
        catch (Exception)
        {
            // Text still renders with Avalonia's own formatter; only trailing punctuation after
            // Latin words in right-to-left text can then appear on the wrong side.
        }
    }

    private static void ReapplyPinnedDescendants(Control source)
    {
        if (source is TextBlock or TextPresenter) return;
        foreach (var visual in source.GetVisualDescendants())
        {
            if (visual is TextBlock block && States.TryGetValue(block, out var a) && a.Alignment != null)
                Apply(block, block.Text);
            else if (visual is TextPresenter presenter && States.TryGetValue(presenter, out var b) && b.Alignment != null)
                Apply(presenter, presenter.Text);
        }
    }

    private static void Apply(Control element, string? text)
    {
        var state = States.GetOrCreateValue(element);
        if (state.Applying) return;
        state.Applying = true;
        try
        {
            // Remove only what this class added; whatever remains is the element's own value.
            state.Alignment?.Dispose();
            state.Alignment = null;
            state.Direction?.Dispose();
            state.Direction = null;

            if (!HasRightToLeftLetter(text) || element.IsSet(Visual.FlowDirectionProperty)) return;
            if (element.FlowDirection == FlowDirection.RightToLeft) return; // already inherited

            // Start/End follow the paragraph direction: pin them to the side they have now.
            var alignment = element.GetValue(TextBlock.TextAlignmentProperty);
            if (alignment is TextAlignment.Start or TextAlignment.End)
            {
                var physical = alignment == TextAlignment.Start ? TextAlignment.Left : TextAlignment.Right;
                state.Alignment = element.SetValue(TextBlock.TextAlignmentProperty, physical, BindingPriority.StyleTrigger);
                if (element.GetValue(TextBlock.TextAlignmentProperty) != physical)
                {
                    // A local value or binding asks for Start/End explicitly. Changing the direction
                    // would move the text to the other side, so this element keeps its paragraph.
                    state.Alignment?.Dispose();
                    state.Alignment = null;
                    return;
                }
            }

            state.Direction = element.SetValue(Visual.FlowDirectionProperty, FlowDirection.RightToLeft, BindingPriority.StyleTrigger);
        }
        finally
        {
            state.Applying = false;
        }
    }

    /// <summary>
    /// Text trimming for the subtitle grid's clip mode. A right-to-left line that does not fit
    /// (narrow window, larger UI scale) is cut at its logical end, so its beginning stays visible:
    /// Avalonia anchors every overflowing line at offset 0, which for right-to-left text hid the
    /// start of the sentence. No ellipsis is drawn. Left-to-right lines are never collapsed and are
    /// clipped exactly as before.
    /// </summary>
    internal sealed class ClipAtEndTrimming : TextTrimming
    {
        internal static readonly ClipAtEndTrimming Instance = new();

        public override TextCollapsingProperties CreateCollapsingProperties(TextCollapsingCreateInfo createInfo)
            => new TextTrailingCharacterEllipsis("\u200B",
                createInfo.FlowDirection == FlowDirection.RightToLeft ? createInfo.Width : double.PositiveInfinity,
                createInfo.TextRunProperties, createInfo.FlowDirection);

        public override string ToString() => "ClipAtEnd";
    }

    internal sealed class NeutralParagraphEndTextFormatter : TextFormatter
    {
        private readonly TextFormatter _inner;
        internal NeutralParagraphEndTextFormatter(TextFormatter inner) => _inner = inner;

        public override TextLine? FormatLine(ITextSource textSource, int firstTextSourceIndex, double paragraphWidth,
            TextParagraphProperties paragraphProperties, TextLineBreak? previousLineBreak = null)
            => _inner.FormatLine(Wrap(textSource, paragraphProperties), firstTextSourceIndex, paragraphWidth, paragraphProperties, previousLineBreak);

        public override TextLine? FormatLine(ITextSource textSource, int firstTextSourceIndex, double paragraphWidth,
            TextParagraphProperties paragraphProperties, TextLineBreak? previousLineBreak, TextRunCache? textRunCache)
            => _inner.FormatLine(Wrap(textSource, paragraphProperties), firstTextSourceIndex, paragraphWidth, paragraphProperties, previousLineBreak, textRunCache);

        // Only right-to-left paragraphs are affected by the left-to-right paragraph end.
        private static ITextSource Wrap(ITextSource source, TextParagraphProperties properties) =>
            properties.FlowDirection == FlowDirection.RightToLeft ? new Source(source) : source;

        private sealed class Source(ITextSource inner) : ITextSource
        {
            public TextRun? GetTextRun(int textSourceIndex)
            {
                var run = inner.GetTextRun(textSourceIndex);
                return run != null && run.GetType() == typeof(TextEndOfParagraph) ? new NeutralEnd(run.Length) : run;
            }
        }

        private sealed class NeutralEnd(int length) : TextEndOfParagraph(length)
        {
            private readonly ReadOnlyMemory<char> _text = new string('\u2029', Math.Max(1, length)).AsMemory(0, length);
            public override ReadOnlyMemory<char> Text => _text;
        }
    }
}
