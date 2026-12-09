using System;
using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.Presenters;
using Avalonia.Interactivity;
using Avalonia.Media;
using Avalonia.Media.TextFormatting;
using Avalonia.VisualTree;
using Nikse.SubtitleEdit.Core.Common;

namespace Nikse.SubtitleEdit.Features.Main.MainHelpers;

/// <summary>
/// Reading order for Hebrew text everywhere in the app, independent of the fixed physical layout.
/// <para>
/// 1. A text block or text box presenter whose text contains right-to-left letters is laid out as a
/// right-to-left paragraph, so punctuation, numbers and Latin words read in the right order. Only
/// that text element changes direction: windows, panels, button rows and the control templates
/// around the text keep their direction, and the text keeps its physical alignment (a left-aligned
/// label stays left-aligned). Latin-only text (shortcuts, paths, time codes) is never touched, and
/// an element whose direction is already set explicitly keeps it.
/// </para>
/// <para>
/// 2. Avalonia 12 feeds the end of a paragraph to the bidi algorithm as the strong left-to-right
/// letter "a". Punctuation that ends a right-to-left paragraph after a Latin word ("ליד
/// Starbucks.") was therefore resolved left to right and drawn on the wrong side. The formatter
/// wrapper presents that end as a paragraph separator, which is neutral, as the Unicode bidi
/// algorithm specifies. Text content is never changed.
/// </para>
/// </summary>
internal static class ContentTextDirection
{
    private static readonly AttachedProperty<bool> ManagedProperty =
        AvaloniaProperty.RegisterAttached<Visual, bool>("SubKitContentDirectionManaged", typeof(ContentTextDirection));
    private static readonly AttachedProperty<bool> AlignmentAdjustedProperty =
        AvaloniaProperty.RegisterAttached<Visual, bool>("SubKitContentDirectionAlignmentAdjusted", typeof(ContentTextDirection));
    private static bool _registered;

    internal static void Register()
    {
        // The formatter lives in Avalonia's service locator, which can be scoped (for example per
        // headless test session), so it is checked on every call; the class handlers are global.
        InstallFormatter();
        if (_registered) return;
        _registered = true;

        TextBlock.TextProperty.Changed.AddClassHandler<TextBlock>((block, _) => Apply(block));
        TextPresenter.TextProperty.Changed.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter));
        Control.LoadedEvent.AddClassHandler<TextBlock>((block, _) => Apply(block), RoutingStrategies.Direct);
        Control.LoadedEvent.AddClassHandler<TextPresenter>((presenter, _) => Apply(presenter), RoutingStrategies.Direct);

        Visual.FlowDirectionProperty.Changed.AddClassHandler<TextBlock>((block, _) => ApplyClip(block));
        TextBlock.TextTrimmingProperty.Changed.AddClassHandler<TextBlock>((block, _) => ApplyClip(block));
        TextBlock.TextWrappingProperty.Changed.AddClassHandler<TextBlock>((block, _) => ApplyClip(block));
        Control.LoadedEvent.AddClassHandler<TextBlock>((block, _) => ApplyClip(block), RoutingStrategies.Direct);
    }

    /// <summary>
    /// A right-to-left line that does not fit (narrow window, larger UI scale) is clipped at its
    /// end, so its beginning stays visible. Avalonia anchors every overflowing line at offset 0,
    /// which for right-to-left text hid the start of the sentence and showed its end. Only
    /// unwrapped, untrimmed right-to-left blocks are affected; text that fits is drawn as before
    /// and no ellipsis is added.
    /// </summary>
    private static void ApplyClip(TextBlock block)
    {
        var clipsRightToLeft = block.FlowDirection == FlowDirection.RightToLeft && block.TextWrapping == TextWrapping.NoWrap;
        if (clipsRightToLeft && ReferenceEquals(block.TextTrimming, TextTrimming.None))
            block.TextTrimming = ClipAtEndTrimming.Instance;
        else if (!clipsRightToLeft && block.TextTrimming is ClipAtEndTrimming)
            block.TextTrimming = TextTrimming.None;
    }

    internal sealed class ClipAtEndTrimming : TextTrimming
    {
        internal static readonly ClipAtEndTrimming Instance = new();
        // A zero-width collapse symbol: the line is cut at its logical end without an ellipsis.
        public override TextCollapsingProperties CreateCollapsingProperties(TextCollapsingCreateInfo createInfo)
            => new TextTrailingCharacterEllipsis("\u200B", createInfo.Width, createInfo.TextRunProperties, createInfo.FlowDirection);
        public override string ToString() => "ClipAtEnd";
    }

    /// <summary>True when the neutral paragraph end is active for all text layout in this process.</summary>
    internal static bool IsFormatterInstalled => TextFormatter.Current is NeutralParagraphEndTextFormatter;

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

    internal static bool HasRightToLeftLetter(string? text) =>
        !string.IsNullOrWhiteSpace(text) && LanguageAutoDetect.ContainsRightToLeftLetter(text);

    private static void Apply(TextBlock block) =>
        Apply(block, block.Text, () => block.TextAlignment, v => block.TextAlignment = v, TextBlock.TextAlignmentProperty);

    private static void Apply(TextPresenter presenter) =>
        Apply(presenter, presenter.Text, () => presenter.TextAlignment, v => presenter.TextAlignment = v, TextPresenter.TextAlignmentProperty);

    private static void Apply(Control element, string? text, Func<TextAlignment> getAlignment, Action<TextAlignment> setAlignment,
        AvaloniaProperty alignmentProperty)
    {
        if (element.GetVisualParent() is not Visual parent) return;
        var rightToLeft = HasRightToLeftLetter(text);
        if (!element.GetValue(ManagedProperty))
        {
            // Leave Latin-only text and explicitly directed elements exactly as they were.
            if (!rightToLeft || element.IsSet(Visual.FlowDirectionProperty)) return;
            element.SetValue(ManagedProperty, true);
        }

        // Undo a previous alignment adjustment before deciding again.
        if (element.GetValue(AlignmentAdjustedProperty))
        {
            element.ClearValue(alignmentProperty);
            element.SetValue(AlignmentAdjustedProperty, false);
        }

        var inherited = parent.FlowDirection;
        if (!rightToLeft || inherited == FlowDirection.RightToLeft)
        {
            element.ClearValue(Visual.FlowDirectionProperty);
            return;
        }

        // Start/End follow the paragraph direction. Pin them to the side they had before, so the
        // reading order changes and the physical position does not.
        var alignment = getAlignment();
        if (alignment is TextAlignment.Start or TextAlignment.End)
        {
            setAlignment(alignment == TextAlignment.Start ? TextAlignment.Left : TextAlignment.Right);
            element.SetValue(AlignmentAdjustedProperty, true);
        }

        element.FlowDirection = FlowDirection.RightToLeft;
    }

    internal sealed class NeutralParagraphEndTextFormatter : TextFormatter
    {
        private readonly TextFormatter _inner;
        internal NeutralParagraphEndTextFormatter(TextFormatter inner) => _inner = inner;

        public override TextLine? FormatLine(ITextSource textSource, int firstTextSourceIndex, double paragraphWidth,
            TextParagraphProperties paragraphProperties, TextLineBreak? previousLineBreak = null)
            => _inner.FormatLine(new Source(textSource), firstTextSourceIndex, paragraphWidth, paragraphProperties, previousLineBreak);

        public override TextLine? FormatLine(ITextSource textSource, int firstTextSourceIndex, double paragraphWidth,
            TextParagraphProperties paragraphProperties, TextLineBreak? previousLineBreak, TextRunCache? textRunCache)
            => _inner.FormatLine(new Source(textSource), firstTextSourceIndex, paragraphWidth, paragraphProperties, previousLineBreak, textRunCache);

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
