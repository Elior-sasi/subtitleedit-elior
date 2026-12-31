$ErrorActionPreference = 'Stop'
$source = $PSScriptRoot
python "$source/apply-waveform-rtl-marker.py"
if ($LASTEXITCODE -ne 0) { throw 'Waveform RTL marker integration failed.' }
python "$source/apply-ost-recovery.py"
if ($LASTEXITCODE -ne 0) { throw 'OST recovery integration failed.' }
$target = 'src/ui/Features/Tools/OstTable'
New-Item -ItemType Directory -Path $target -Force | Out-Null
Copy-Item "$source/OstTableWindow.cs" "$target/OstTableWindow.cs" -Force
Copy-Item "$source/MainViewModel.OstTable.cs" 'src/ui/Features/Main/MainViewModel.OstTable.cs' -Force
Copy-Item "$source/OstTableTests.cs" 'tests/UI/Features/Main/OstTableTests.cs' -Force

$path = 'src/ui/Features/Main/Layout/InitToolbar.cs'
$text = Get-Content $path -Raw
$needle = '        if (appearance.ToolbarShowFind)'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'OST toolbar anchor changed upstream.' }
$button = @'
        stackPanelLeft.Children.Add(vm.MakeOstToolbar());
        isLastSeparator = false;

'@
$text = $text.Replace($needle, $button + $needle)
Set-Content $path $text -Encoding utf8

# Professional editing access reuses the native frame/split/compare engines.
Copy-Item "$source/MainViewModel.ProEditing.cs" 'src/ui/Features/Main/MainViewModel.ProEditing.cs' -Force
Copy-Item "$source/SubtitleLineViewModel.ProEditing.cs" 'src/ui/Features/Main/SubtitleLineViewModel.ProEditing.cs' -Force
Copy-Item "$source/ProEditingTests.cs" 'tests/UI/Features/Main/ProEditingTests.cs' -Force
$path = 'src/ui/Features/Main/Layout/InitToolbar.cs'
$text = Get-Content $path -Raw
$needle = '        stackPanelLeft.Children.Add(vm.MakeOstToolbar());'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Frame toolbar anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n        // Frame actions moved to main menu.")
Set-Content $path $text -Encoding utf8

# Direct frame transport in the video player controls, right after the Play slot.
# The player's own item order/visibility is respected: a hidden Play stays hidden.
$path = 'src/ui/Controls/VideoPlayer/VideoPlayerControl.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
function ExactVideo([string]$text, [string]$needle, [string]$replacement) {
    if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw "Video frame controls anchor changed upstream: $needle" }
    return $text.Replace($needle, $replacement)
}
$transportRow = if ($text.Contains('_gridProgress.Add(control, 2, column);')) { 2 } else { 0 }
$text = ExactVideo $text '        private readonly StackPanel _panelVolume;' @'
        private readonly StackPanel _panelVolume;
        private Control? _customFrameControls;

        /// <summary>Frame back/forward arrows placed directly after the Play slot.</summary>
        public Control? CustomFrameControls
        {
            get => _customFrameControls;
            set { _customFrameControls = value; ApplyControlsLayout(Se.Settings.Video.ControlsItems); }
        }

        private void AddCustomFrameControls(ref SeVideoControlsItemType? previousType)
        {
            if (_customFrameControls == null) return;
            var frameColumn = _gridProgress.ColumnDefinitions.Count;
            _gridProgress.ColumnDefinitions.Add(new ColumnDefinition(GridLength.Auto));
            _customFrameControls.Margin = previousType == null ? new Thickness(0) : new Thickness(3, 0, 0, 0);
            _gridProgress.Add(_customFrameControls, CUSTOM_TRANSPORT_ROW, frameColumn);
            previousType = SeVideoControlsItemType.Play;
        }
'@
$text = $text.Replace('CUSTOM_TRANSPORT_ROW', [string]$transportRow)
$text = ExactVideo $text "                if (control == null)`n" @'
                if (item.Type == SeVideoControlsItemType.Play && !item.IsVisible)
                {
                    AddCustomFrameControls(ref previousType);
                    continue;
                }

                if (control == null)
'@ + "`n"
$needle = "                _gridProgress.Add(control, $transportRow, column);"
$text = ExactVideo $text $needle @"
$needle
                if (item.Type == SeVideoControlsItemType.Play)
                {
                    AddCustomFrameControls(ref previousType);
                }
"@
Set-Content $path $text -Encoding utf8
$path = 'src/ui/Features/Main/Layout/InitVideoPlayer.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
$text = ExactVideo $text '        vm.VideoPlayerControl = control;' "        vm.VideoPlayerControl = control;`n        control.CustomFrameControls = vm.MakeVideoFrameControls();"
Set-Content $path $text -Encoding utf8

# Local edition matching is proposal-only until individually approved.
Copy-Item "$source/VideoEditionSync.cs" 'src/ui/Features/Main/MainHelpers/VideoEditionSync.cs' -Force
Copy-Item "$source/MainViewModel.VideoEdition.cs" 'src/ui/Features/Main/MainViewModel.VideoEdition.cs' -Force
Copy-Item "$source/VideoEditionTests.cs" 'tests/UI/Features/Main/VideoEditionTests.cs' -Force
Copy-Item "$source/DirectorQuestions.cs" 'src/ui/Features/Main/MainHelpers/DirectorQuestions.cs' -Force
Copy-Item "$source/MainViewModel.DirectorQuestions.cs" 'src/ui/Features/Main/MainViewModel.DirectorQuestions.cs' -Force
Copy-Item "$source/DirectorQuestionsTests.cs" 'tests/UI/Features/Main/DirectorQuestionsTests.cs' -Force


$path = 'src/ui/UI.csproj'
$text = Get-Content $path -Raw
$match = [regex]::Match($text, '<PackageReference Include="Avalonia" Version="([^"]+)"')
if (-not $match.Success) { throw 'Could not determine Avalonia version.' }
$reference = '<PackageReference Include="Avalonia.Controls.DataGrid" Version="' + '12.1.2' + '" />'
$text = $text.Replace('<PackageReference Include="Avalonia.Desktop"', $reference + "`n`t`t<PackageReference Include=`"Avalonia.Desktop`"")
Set-Content $path $text -Encoding utf8

# Main UI keeps its physical layout regardless of UI language. Subtitle text remains RTL.
$path = 'src/ui/Features/Main/MainView.cs'
$text = Get-Content $path -Raw
$needle = '        var root = new DockPanel { Background = EditorChrome.WindowBrush };'
if (-not $text.Contains($needle)) { throw 'Main root layout anchor changed.' }
$text = $text.Replace($needle, '        var root = new DockPanel { Background = EditorChrome.WindowBrush, FlowDirection = Avalonia.Media.FlowDirection.LeftToRight };')
$needle = '        root.Children.Add(_vm.ContentGrid);'
if (-not $text.Contains($needle)) { throw 'Main content anchor changed.' }
$text = $text.Replace($needle, '        root.Children.Add(_vm.MakeOstHost(_vm.ContentGrid));')
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Main/MainHelpers/RightToLeftHelper.cs'
$text = Get-Content $path -Raw
$text = $text.Replace('            tableView.FlowDirection = flowDirection;', '            tableView.FlowDirection = FlowDirection.LeftToRight;')
# The embedded OST panel controls its own direction; the main RTL sweep must not touch it.
$needle = '        if (visual is ComboBox)'
$text = $text.Replace($needle, "        if (visual is Nikse.SubtitleEdit.Features.Tools.OstTable.OstTableView) return;`n`n" + $needle)
Set-Content $path $text -Encoding utf8

# Save the OST project before the main editor starts its close/cleanup sequence.
$path = 'src/ui/Features/Main/MainViewModel.cs'
$text = Get-Content $path -Raw
$needle = "    internal async void OnClosing(object? sender, WindowClosingEventArgs e)`n    {"
if (-not $text.Contains($needle)) {
    $text = $text.Replace("`r`n", "`n")
}
if (-not $text.Contains($needle)) { throw 'Main close handler anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        if (!SaveOstBeforeClosing()) { e.Cancel = true; return; }")
$needle = "    private async Task<bool> HasChangesContinue()`n    {"
if (-not $text.Contains($needle)) { throw 'Document switch guard anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        if (!SaveOstBeforeClosing()) return false;")
$needle = "    private void ResetSubtitle(SubtitleFormat? format = null)`n    {"
if (-not $text.Contains($needle)) {
    $needle = "    private void ResetSubtitle(SubtitleFormat? format = null, bool keepVideo = false)`n    {"
}
if (-not $text.Contains($needle)) { throw 'New document anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        NewOstDocument();")
Set-Content $path $text -Encoding utf8

# Carry OST history alongside native snapshots and their copies, without changing save tracking.
$historyPatches = @(
    @{ Path = 'src/ui/Logic/UndoRedo/UndoRedoItem.cs'; Anchor = '    public long VideoOffsetInMs { get; set; }'; After = @'
    internal MainViewModel.OstUndoState? CustomOstUndoState { get; set; }
    internal int CustomOstDocumentGeneration { get; set; }
'@
    },
    @{ Path = 'src/ui/Logic/UndoRedo/UndoRedoItem.cs'; Anchor = '            VideoOffsetInMs = item.VideoOffsetInMs,'; After = @'
            CustomOstUndoState = item.CustomOstUndoState,
            CustomOstDocumentGeneration = item.CustomOstDocumentGeneration,
'@
    },
    @{ Path = 'src/ui/Features/Main/MainViewModel.cs'; Anchor = '            VideoOffsetInMs = Se.Settings.General.CurrentVideoOffsetInMs,'; After = @'
            CustomOstUndoState = IsCurrentOstUndoState(_ostUndoState) ? _ostUndoState : null,
            CustomOstDocumentGeneration = _ostDocumentGeneration,
'@
    },
    @{ Path = 'src/ui/Features/Main/MainViewModel.cs'; Anchor = '        RestoreOriginalState(undoRedoObject);'; After = '        RestoreOstUndoState(undoRedoObject);' },
    @{ Path = 'src/ui/Features/Main/MainViewModel.cs'; Anchor = '            hash = hash * 23 + Se.Settings.General.CurrentVideoOffsetInMs.GetHashCode();'; After = '            if (IsCurrentOstUndoState(_ostUndoState)) hash = hash * 23 + _ostUndoState!.Revision;' }
)
foreach ($patch in $historyPatches) {
    $text = Get-Content $patch.Path -Raw
    if (([regex]::Matches($text, [regex]::Escape($patch.Anchor))).Count -ne 1) {
        throw "OST undo anchor changed: $($patch.Anchor)"
    }
    $text = $text.Replace($patch.Anchor, $patch.Anchor + "`n" + $patch.After)
    Set-Content $patch.Path $text -Encoding utf8
}

# A slightly misplaced caret must not strand the last letter in the next cue.
$path = 'src/ui/Features/Main/MainViewModel.cs'
$text = Get-Content $path -Raw
$needle = '        var textIndex = atTextBoxPosition && !originalHasFocus ? EditTextBox.SelectionStart : -1;'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Caret split anchor changed upstream.' }
$text = $text.Replace($needle, '        var textIndex = atTextBoxPosition && !originalHasFocus ? KeepFinalLetterInCaretSplit(s.Text, EditTextBox.SelectionStart) : -1;')
$needle = '        var originalSplit = GetOriginalSplit(s, language, originalHasFocus ? EditTextBoxOriginal.SelectionStart : -1);'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Original caret split anchor changed upstream.' }
$text = $text.Replace($needle, '        var originalSplit = GetOriginalSplit(s, language, originalHasFocus ? KeepFinalLetterInCaretSplit(s.OriginalText, EditTextBoxOriginal.SelectionStart) : -1);')
Set-Content $path $text -Encoding utf8

# A display-only marker shares the existing number column, preserving saved widths/order.
$path = 'src/ui/Features/Main/SubtitleLineViewModel.cs'
$text = Get-Content $path -Raw
$needle = '    public string NumberDisplay => IsReferenceOnly ? string.Empty : Number.ToString(CultureInfo.InvariantCulture);'
if (-not $text.Contains($needle)) { throw 'Number display anchor changed.' }
$text = $text.Replace($needle, @'
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(NumberDisplay))]
    private bool _isInOst;

    public string NumberDisplay => IsReferenceOnly ? string.Empty : Number.ToString(CultureInfo.InvariantCulture) + (IsInOst ? " ✓" : "");
'@)
Set-Content $path $text -Encoding utf8

# Update the toolbar action immediately when the selection changes.
$path = 'src/ui/Features/Main/Layout/InitListViewAndEditBox.cs'
$text = Get-Content $path -Raw
$needle = '        vm.SubtitleGrid.SelectionChanged += vm.SubtitleGrid_SelectionChanged;'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Main selection anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        vm.SubtitleGrid.SelectionChanged += (_, _) => vm.RefreshOstToolbar();")
Set-Content $path $text -Encoding utf8

# Text direction is separate from the fixed physical editor layout.
Copy-Item "$source/MenuTextDirection.cs" 'src/ui/Features/Main/MainHelpers/MenuTextDirection.cs' -Force
# Hebrew reading order per text element (labels, status, text boxes) and Avalonia's paragraph end fix.
Copy-Item "$source/ContentTextDirection.cs" 'src/ui/Features/Main/MainHelpers/ContentTextDirection.cs' -Force
Copy-Item "$source/ContentTextDirectionTests.cs" 'tests/UI/Features/Main/ContentTextDirectionTests.cs' -Force
$path = 'src/ui/Features/Main/MainView.cs'
$text = Get-Content $path -Raw
$needle = '        ApplyEditorStyles();'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Main menu style anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        MainHelpers.MenuTextDirection.AddStyles(Styles);`n        MainHelpers.ContentTextDirection.Register();")
Set-Content $path $text -Encoding utf8

# Preconfigure the existing local AI review flow without shipping user settings.
Copy-Item "$source/CustomHebrewAiReview.cs" 'src/ui/Features/Tools/AiReview/CustomHebrewAiReview.cs' -Force
$path = 'src/ui/Features/Tools/AiReview/AiReviewViewModel.cs'
$text = Get-Content $path -Raw
$needle = '        _windowService = windowService;'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'AI review settings anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n        if (CustomHebrewAiReview.ApplyDefaults(Se.Settings.Tools.AiReview)) Se.SaveSettings();")
Set-Content $path $text -Encoding utf8

# The editor's break/unbreak action also cleans spacing in the selected rows.
$path = 'src/ui/Features/Main/MainViewModel.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
$needle = '            s.Text = Utilities.AutoBreakLine(s.Text, language);'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Auto-break spacing anchor changed upstream.' }
$text = $text.Replace($needle, '            s.Text = Utilities.AutoBreakLine(SubtitleLineSpacing.Clean(s.Text, language), language);')
$needle = @'
            s.Text = hasBreak
                ? Utilities.UnbreakLine(s.Text)
                : Utilities.AutoBreakLine(s.Text, Se.Settings.General.SubtitleLineMaximumLength, 0, language);
'@
$needle = $needle.Replace("`r`n", "`n")
$replacement = @'
            var cleanText = SubtitleLineSpacing.Clean(s.Text, language);
            s.Text = hasBreak
                ? SubtitleLineSpacing.ToSingleLine(cleanText)
                : Utilities.AutoBreakLine(cleanText, Se.Settings.General.SubtitleLineMaximumLength, 0, language);
'@
$replacement = $replacement.Replace("`r`n", "`n")
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Toggle-break spacing anchor changed upstream.' }
$text = $text.Replace($needle, $replacement)
Set-Content $path $text -Encoding utf8

# Custom deterministic QC lives in the main list and shares the existing rule profiles.
Copy-Item "$source/LocalNameSuggestions.cs" 'src/ui/Features/Main/MainHelpers/LocalNameSuggestions.cs' -Force
Copy-Item "$source/MainViewModel.LocalNames.cs" 'src/ui/Features/Main/MainViewModel.LocalNames.cs' -Force
Copy-Item "$source/LocalNameTests.cs" 'tests/UI/Features/Main/LocalNameTests.cs' -Force
Copy-Item "$source/GuideDraft.cs" 'src/ui/Features/Main/MainHelpers/GuideDraft.cs' -Force
Copy-Item "$source/GuideResearch.cs" 'src/ui/Features/Main/MainHelpers/GuideResearch.cs' -Force
Copy-Item "$source/GuideResearchTests.cs" 'tests/UI/Features/Main/GuideResearchTests.cs' -Force
Copy-Item "$source/HebrewNiqqud.cs" 'src/ui/Features/Main/MainHelpers/HebrewNiqqud.cs' -Force
Copy-Item "$source/MainViewModel.GuideDraft.cs" 'src/ui/Features/Main/MainViewModel.GuideDraft.cs' -Force
Copy-Item "$source/MainViewModel.Niqqud.cs" 'src/ui/Features/Main/MainViewModel.Niqqud.cs' -Force
Copy-Item "$source/GuideDraftNiqqudTests.cs" 'tests/UI/Features/Main/GuideDraftNiqqudTests.cs' -Force
Copy-Item "$source/CompactDialogTests.cs" 'tests/UI/Features/Main/CompactDialogTests.cs' -Force
Copy-Item "$source/CustomQc.cs" 'src/ui/Features/Main/MainHelpers/CustomQc.cs' -Force
Copy-Item "$source/MainViewModel.CustomQc.cs" 'src/ui/Features/Main/MainViewModel.CustomQc.cs' -Force
Copy-Item "$source/SeCustomQc.cs" 'src/ui/Logic/Config/SeCustomQc.cs' -Force
$path = 'src/ui/Logic/Config/SeTools.cs'
$text = Get-Content $path -Raw
$needle = '    public SeAiReview AiReview { get; set; } = new();'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'QC settings anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n    public SeCustomQc CustomQc { get; set; } = new();")
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Main/Layout/InitToolbar.cs'
$text = Get-Content $path -Raw
$needle = '        stackPanelLeft.Children.Add(vm.MakeOstToolbar());'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'QC toolbar anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n        stackPanelLeft.Children.Add(vm.MakeCustomQcToolbar());")
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Main/SubtitleLineViewModel.cs'
$text = Get-Content $path -Raw
$needle = '    private bool _isInOst;'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'QC marker anchor changed upstream.' }
$fields = @'
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(NumberDisplay))]
    [NotifyPropertyChangedFor(nameof(AccessibleErrorText))]
    private string _customQcSummary = string.Empty;

    [ObservableProperty]
    private string _customEditorQcSummary = string.Empty;

    [ObservableProperty]
    private string? _customReadingSpeedTip;
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(NumberDisplay))]
    [NotifyPropertyChangedFor(nameof(AccessibleErrorText))]
    private string _customNameSummary = string.Empty;
'@
$text = $text.Replace($needle, $needle + "`n`n" + $fields)
$needle = '+ (IsInOst ? " ✓" : "");'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'QC number display anchor changed upstream.' }
$text = $text.Replace($needle, '+ (IsInOst ? " ✓" : "") + (string.IsNullOrEmpty(CustomQcSummary) ? "" : " ⚠") + (string.IsNullOrEmpty(CustomNameSummary) ? "" : CustomNameSummary.StartsWith("✕", StringComparison.Ordinal) ? " שמות ✕" : CustomNameSummary.StartsWith("?", StringComparison.Ordinal) ? " שמות ?" : " שמות ✓");')
$needle = '            return errors?.ToString() ?? string.Empty;'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'QC accessibility anchor changed upstream.' }
$text = $text.Replace($needle, '            if (!string.IsNullOrEmpty(CustomNameSummary)) Add(CustomNameSummary);' + "`n" + '            if (!string.IsNullOrEmpty(CustomQcSummary)) Add(CustomQcSummary.Replace("\n", ", "));' + "`n" + $needle)
Set-Content $path $text -Encoding utf8

# Project workflow, installed-user data and settings backup controls.
foreach ($name in @('CustomProject.cs', 'CustomWindowsIntegration.cs', 'CustomSettingsUi.cs', 'ProjectArchive.cs', 'CloudMfaClient.cs', 'CustomTranslateBatch.cs')) {
    Copy-Item "$source/$name" "src/ui/Features/Main/MainHelpers/$name" -Force
}
Copy-Item "$source/ProjectEpisodeContext.cs" 'src/ui/Features/Main/MainHelpers/ProjectEpisodeContext.cs' -Force
Copy-Item "$source/MainViewModel.EpisodeContext.cs" 'src/ui/Features/Main/MainViewModel.EpisodeContext.cs' -Force
Copy-Item "$source/EpisodeContextTests.cs" 'tests/UI/Features/Main/EpisodeContextTests.cs' -Force
Copy-Item "$source/MainViewModel.CustomProject.cs" 'src/ui/Features/Main/MainViewModel.CustomProject.cs' -Force
Copy-Item "$source/MainViewModel.ProjectArchive.cs" 'src/ui/Features/Main/MainViewModel.ProjectArchive.cs' -Force
Copy-Item "$source/MainViewModel.BatchTranslate.cs" 'src/ui/Features/Main/MainViewModel.BatchTranslate.cs' -Force
$path = 'src/ui/Features/Main/Layout/InitToolbar.cs'
$text = Get-Content $path -Raw
$needle = '        stackPanelLeft.Children.Add(vm.MakeCustomQcToolbar());'
if (-not $text.Contains($needle)) { throw 'Project toolbar anchor changed.' }
$text = $text.Replace($needle, $needle + "`n        // Project actions moved to main menu.")
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Main/SubtitleLineViewModel.cs'
$text = Get-Content $path -Raw
$needle = '    public string NumberDisplay =>'
if (-not $text.Contains($needle)) { throw 'Project display marker anchor changed.' }
$text = $text.Replace($needle, @'
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(NumberDisplay))]
    private string _customWorkMarker = "";
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(AccessibleErrorText))]
    private string _customWorkDescription = "";
    [ObservableProperty]
    [NotifyPropertyChangedFor(nameof(IsCustomRowHidden))]
    private bool _isOstFilterExcluded;
    public bool IsCustomRowHidden => IsHidden || IsOstFilterExcluded;

    public string NumberDisplay =>
'@)
$text = $text.Replace('(IsInOst ? " ✓" : "")', '(IsInOst ? " ✓" : "") + CustomWorkMarker')
$needle = '    private bool _isHidden;'
if (-not $text.Contains($needle)) { throw 'Hidden row anchor changed.' }
$text = $text.Replace($needle, '    [NotifyPropertyChangedFor(nameof(IsCustomRowHidden))]' + "`n" + $needle)
Set-Content $path $text -Encoding utf8
$path = 'src/ui/Features/Main/Layout/InitListViewAndEditBox.cs'
$text = Get-Content $path -Raw
$text = $text.Replace('new Binding(nameof(SubtitleLineViewModel.IsHidden)) { Converter = inverseBooleanConverter }', 'new Binding(nameof(SubtitleLineViewModel.IsCustomRowHidden)) { Converter = inverseBooleanConverter }')
# A live diagnostic between the text header and the editor.
$needle = '        textEditGrid.Add(buttonPanel, 1, 2);'
if (-not $text.Contains($needle)) {
    $needle = '        textEditGrid.Add(new Border { Child = buttonPanel, Margin = new Thickness(6, 3, 3, 3) }, 1, 2);'
}
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Selected subtitle QC display anchor changed.' }
$text = $text.Replace($needle, $needle + @'

        var qcSummaryPath = nameof(vm.SelectedSubtitle) + "." + nameof(SubtitleLineViewModel.CustomEditorQcSummary);
        textCharsSecLabel.Bind(ToolTip.TipProperty, new Binding(nameof(vm.SelectedSubtitle) + "." +
            nameof(SubtitleLineViewModel.CustomReadingSpeedTip)) { Source = vm });
        var qcSummary = new TextBlock
        {
            Name = "CustomSelectedSubtitleQc",
            FlowDirection = FlowDirection.RightToLeft,
            TextWrapping = TextWrapping.NoWrap,
            TextTrimming = TextTrimming.CharacterEllipsis,
            MaxLines = 1,
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Center,
            FontSize = UiUtil.ScaledFontSize(12),
            [UiUtil.DesignFontSizeProperty] = 12,
        };
        qcSummary.Bind(TextBlock.TextProperty, new Binding(qcSummaryPath) { Source = vm });
        qcSummary.Bind(Visual.IsVisibleProperty, new Binding(qcSummaryPath)
            { Source = vm, Converter = Avalonia.Data.Converters.StringConverters.IsNotNullOrEmpty, FallbackValue = false });
        qcSummary.Bind(ToolTip.TipProperty, new Binding(qcSummaryPath) { Source = vm });
        // Reserve room for one compact line even when the message is hidden, so typing
        // does not move or resize either editor.
        var qcRow = Grid.GetRow(textEditor);
        foreach (var child in textEditGrid.Children)
        {
            var row = Grid.GetRow(child);
            if (row >= qcRow)
            {
                Grid.SetRow(child, row + 1);
            }
        }
        textEditGrid.RowDefinitions.Insert(qcRow, new RowDefinition(new GridLength(UiUtil.ScaledFontSize(18))));
        Grid.SetRow(qcSummary, qcRow);
        Grid.SetColumnSpan(qcSummary, 3);
        textEditGrid.Children.Add(qcSummary);
'@)
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Logic/Config/Se.cs'
$text = Get-Content $path -Raw
$needle = '        IsPortable = !IsInstalledInProgramFiles;'
if (-not $text.Contains($needle)) { throw 'Installed data anchor changed.' }
$text = $text.Replace($needle, '        var customInstalled = System.IO.File.Exists(Path.Combine(AppContext.BaseDirectory, "custom-installed.json"));' + "`n" + '        IsPortable = !IsInstalledInProgramFiles && !customInstalled;')
$needle = '        DataFolder = ResolveDataFolder(IsPortable, ExePath, GetApplicationDataFolder());'
$text = $text.Replace($needle, '        DataFolder = customInstalled ? Path.Combine(GetApplicationDataFolder(), "Subtitle Edit Elior") : ResolveDataFolder(IsPortable, ExePath, GetApplicationDataFolder());')
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Options/Settings/SettingsWindow.cs'
$text = Get-Content $path -Raw
$needle = '        Content = page;'
if (-not $text.Contains($needle)) { throw 'Settings page anchor changed.' }
$text = $text.Replace($needle, '        Content = Nikse.SubtitleEdit.Features.Main.MainHelpers.CustomSettingsUi.Wrap(page, this, vm.CustomReloadSettings);')
Set-Content $path $text -Encoding utf8
$path = 'src/ui/Features/Options/Settings/SettingsViewModel.cs'
$text = Get-Content $path -Raw
$needle = '    private async Task ImportSettings()'
if (-not $text.Contains($needle)) { throw 'Settings import anchor changed.' }
# Insert before the command attribute, so the new method is not treated as a relay command.
$text = $text.Replace("    [RelayCommand]`n" + $needle, "    internal void CustomReloadSettings() { LoadSettings(); SettingsImported = true; SettingsReplaced = true; }`n`n    [RelayCommand]`n" + $needle)
if (-not $text.Contains('internal void CustomReloadSettings')) {
    $text = $text.Replace("`r`n", "`n")
    $text = $text.Replace("    [RelayCommand]`n" + $needle, "    internal void CustomReloadSettings() { LoadSettings(); SettingsImported = true; SettingsReplaced = true; }`n`n    [RelayCommand]`n" + $needle)
}
if (-not $text.Contains('internal void CustomReloadSettings')) { throw 'Settings reload hook missing.' }
Set-Content $path $text -Encoding utf8

Copy-Item "$source/ProjectWorkflowTests.cs" 'tests/UI/Features/Main/ProjectWorkflowTests.cs' -Force
Copy-Item "$source/BatchTranslateTests.cs" 'tests/UI/Features/Main/BatchTranslateTests.cs' -Force

$path = 'src/ui/Features/Main/SubtitleLineViewModel.cs'
$text = Get-Content $path -Raw
$needle = '            return errors?.ToString() ?? string.Empty;'
$text = $text.Replace($needle, '            if (!string.IsNullOrEmpty(CustomWorkDescription)) Add(CustomWorkDescription);' + "`n" + $needle)
Set-Content $path $text -Encoding utf8

# Opt-in single-row advance after the ordinary stamp-end command. Keep all early
# guards, batch timing, explicit end-and-next commands and manual editors intact.
$path = 'src/ui/Logic/Config/SeTools.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
$needle = '    public SeCustomQc CustomQc { get; set; } = new();'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Timing settings anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n    public bool AutoAdvanceOnSetEnd { get; set; } = false;`n    public bool OpenNewSubtitleInSeparateWindow { get; set; }")
Set-Content $path $text -Encoding utf8
$path = 'src/ui/Features/Main/MainViewModel.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
# Route the regular New action, including its toolbar button and shortcut.
$needle = "    private async Task CommandFileNew()`n    {"
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'New subtitle command anchor changed upstream.' }
$text = $text.Replace($needle, $needle + @'

        if (Se.Settings.Tools.OpenNewSubtitleInSeparateWindow)
        {
            try { Layout.MainWindowFactory.OpenNewWindow(startEmpty: true); }
            catch (Exception ex)
            {
                Se.LogError(ex, "Open empty subtitle window failed");
                ShowStatus("לא ניתן לפתוח חלון כתוביות חדש.", 8000);
            }
            return;
        }

'@)
$needle = '    internal void OnLoaded()'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'New window startup anchor changed upstream.' }
$text = $text.Replace($needle, "    internal bool CustomStartWithEmptySubtitle { get; set; }`n`n" + $needle)
$needle = '        if (Program.FileOpenedViaActivation &&'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'File activation anchor changed upstream.' }
$text = $text.Replace($needle, @'
        if (CustomStartWithEmptySubtitle)
        {
            // New subtitle documents do not reopen the last file or claim startup activation.
        }
        else if (Program.FileOpenedViaActivation &&
'@)
$factory = 'src/ui/Features/Main/Layout/MainWindowFactory.cs'
$factoryText = (Get-Content $factory -Raw).Replace("`r`n", "`n")
foreach ($pair in @(
    @{ Old = 'public static Window Create(bool isPrimary)'; New = 'public static Window Create(bool isPrimary, bool startEmpty = false)' },
    @{ Old = '        var mainView = new MainView();'; New = "        var mainView = new MainView();`n        if (startEmpty && mainView.DataContext is MainViewModel vm) vm.CustomStartWithEmptySubtitle = true;" },
    @{ Old = "public static void OpenNewWindow()`n    {`n        var window = Create(isPrimary: false);"; New = "public static void OpenNewWindow() => OpenNewWindow(false);`n`n    internal static void OpenNewWindow(bool startEmpty)`n    {`n        var window = Create(isPrimary: false, startEmpty: startEmpty);" }
)) {
    if (([regex]::Matches($factoryText, [regex]::Escape($pair.Old))).Count -ne 1) { throw 'Empty subtitle window factory anchor changed upstream.' }
    $factoryText = $factoryText.Replace($pair.Old, $pair.New)
}
Set-Content $factory $factoryText -Encoding utf8
$start = $text.IndexOf('    private void WaveformSetEnd()')
$end = $text.IndexOf('    [RelayCommand]', $start)
if ($start -lt 0 -or $end -lt 0) { throw 'Stamp-end method anchor changed upstream.' }
$method = $text.Substring($start, $end - $start)
$selectionAnchor = '        var videoPositionSeconds = vp.Position;'
if (([regex]::Matches($method, [regex]::Escape($selectionAnchor))).Count -ne 1) { throw 'Stamp-end selection snapshot anchor changed upstream.' }
$selectionPatch = @'
        TableViewExtras.SyncSelectedItemsWithSelection(SubtitleGrid);
        var advanceAfterStamp = Se.Settings.Tools.AutoAdvanceOnSetEnd && SubtitleGridSelectedCount == 1;
        var videoPositionSeconds = vp.Position;
'@
$method = $method.Replace($selectionAnchor, $selectionPatch)
$needle = '        _updateAudioVisualizer = true;' 
if (([regex]::Matches($method, [regex]::Escape($needle))).Count -ne 1) { throw 'Stamp-end completion anchor changed upstream.' }
$replacement = @'
        _updateAudioVisualizer = true;
        if (advanceAfterStamp)
        {
            AdvanceAfterStampEnd(s, videoPositionSeconds);
        }
'@
$patched = $method.Replace($needle, $replacement)
$text = $text.Substring(0, $start) + $patched + $text.Substring($end)
# The explicit command always advances, independently of the opt-in ordinary stamp.
$start = $text.IndexOf('    private void WaveformSetEndAndGoToNext()')
$end = $text.IndexOf('    [RelayCommand]', $start)
if ($start -lt 0 -or $end -lt 0) { throw 'End-and-next method anchor changed upstream.' }
$method = $text.Substring($start, $end - $start)
$needle = '        SelectAndScrollToRow(idx + 1);'
if (([regex]::Matches($method, [regex]::Escape($needle))).Count -ne 1) { throw 'End-and-next selection anchor changed upstream.' }
$method = $method.Replace($needle, '        AdvanceAfterStampEnd(s, videoPositionSeconds);')
$text = $text.Substring(0, $start) + $method + $text.Substring($end)
$needle = "    private void SelectCurrentSubtitleAtPlayhead(double mediaPlayerSeconds, List<SubtitleLineViewModel> subtitle)`n    {"
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Playhead selection anchor changed upstream.' }
$text = $text.Replace($needle, $needle + "`n        if (HoldStampEndAdvanceSelection(mediaPlayerSeconds)) return;")
$needle = "        var selectedItems = alreadyOrderedSelection ?? SubtitleGridSelectedItemsWithReference;`n        var outgoing = SelectedSubtitle;"
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Waveform selection synchronization anchor changed upstream.' }
$text = $text.Replace($needle, "        var selectedItems = alreadyOrderedSelection ?? SubtitleGridSelectedItemsWithReference;`n        RefreshWaveformSelection(selectedItems.Cast<SubtitleLineViewModel>());`n        var outgoing = SelectedSubtitle;")
Set-Content $path $text -Encoding utf8


$path = 'src/ui/Features/Main/Layout/InitMenu.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
$needle = "        menu.DataContext = vm;`n        menu.Items.Clear();"
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Main menu anchor changed.' }
$frameAnchor = "        menu.Items.Add(new MenuItem`n        {`n            Header = l.Synchronization,"
if (-not $text.Contains($frameAnchor)) {
    $frameAnchor = "        menu.Items.Add(new MenuItem`n        {`n            Name = nameof(l.Synchronization),`n            Header = l.Synchronization,"
}
$projectAnchor = "        menu.Items.Add(new MenuItem`n        {`n            Header = l.Options,"
if (-not $text.Contains($projectAnchor)) {
    $projectAnchor = "        menu.Items.Add(new MenuItem`n        {`n            Name = nameof(l.Options),`n            Header = l.Options,"
}
foreach ($anchor in @($frameAnchor, $projectAnchor)) {
    if (([regex]::Matches($text, [regex]::Escape($anchor))).Count -ne 1) { throw 'Custom menu placement anchor changed.' }
}
$text = $text.Replace($frameAnchor, "        menu.Items.Add(vm.MakeProEditingMenu());`n`n" + $frameAnchor)
$text = $text.Replace($projectAnchor, "        menu.Items.Add(vm.MakeCustomProjectMenu());`n`n" + $projectAnchor)
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Options/Settings/SettingsViewModel.cs'
$text = Get-Content $path -Raw
$needle = 'UiTheme.GetUnscaledContent(Window) is SettingsPage page'
if (-not $text.Contains($needle)) { throw 'Settings page lookup anchor changed.' }
$text = $text.Replace($needle, 'Nikse.SubtitleEdit.Features.Main.MainHelpers.CustomSettingsUi.FindPage(Window) is SettingsPage page')
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Controls/VideoPlayer/VideoPlayerControl.cs'
$text = Get-Content $path -Raw
$text = $text.Replace('Se.Language.Options.Settings.VideoControlsPreviousSubtitle,', '"הכתובית הקודמת",').Replace('Se.Language.Options.Settings.VideoControlsNextSubtitle,', '"הכתובית הבאה",')
Set-Content $path $text -Encoding utf8

# Preserve native player for preferences unrelated to player/layout.
$path = 'src/ui/Features/Main/MainViewModel.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
function ReplaceSettingsAnchor([string]$needle, [string]$replacement) {
    if (([regex]::Matches($script:text, [regex]::Escape($needle))).Count -ne 1) { throw "Player settings anchor changed: $needle" }
    $script:text = $script:text.Replace($needle, $replacement)
}
$baselineVariable = if ($text.Contains('var oldSettingsSerialized = SettingsChangeSnapshot.Take();')) { 'oldSettingsSerialized' } else { 'oldSettngsSerialized' }
$baselineAnchor = "        var ${baselineVariable} = SettingsChangeSnapshot.Take();"
ReplaceSettingsAnchor $baselineAnchor ($baselineAnchor + "`n        _customPlayerSettingsBaseline = ${baselineVariable};")
$usesSavedLayoutParameter = $text.Contains('    public void ApplySettings(bool useSavedLayoutAndZoom = false)')
$applySettingsSignature = if ($usesSavedLayoutParameter) { '    public void ApplySettings(bool useSavedLayoutAndZoom = false)' } else { '    public void ApplySettings()' }
$layoutGuard = if ($usesSavedLayoutParameter) { 'useSavedLayoutAndZoom' } else { '_applyLayoutAndZoomFromSettings' }
ReplaceSettingsAnchor "$applySettingsSignature`n    {" @"
$applySettingsSignature
    {
        var currentPlayerSettings = SettingsChangeSnapshot.Take();
        var preserveCustomPlayer = !$layoutGuard &&
            CustomCanKeepPlayer(_customPlayerSettingsBaseline, currentPlayerSettings);
"@
ReplaceSettingsAnchor "            InitializeLibMpv();`n            InitializeFfmpeg();" @'
            if (!preserveCustomPlayer)
            {
                InitializeLibMpv();
                InitializeFfmpeg();
            }
'@
$start = $text.IndexOf($applySettingsSignature)
$end = $text.IndexOf('        UpdateVideoOffsetStatus();', $start)
if ($start -lt 0 -or $end -lt 0) { throw 'ApplySettings scope missing.' }
$part = $text.Substring($start, $end - $start)
# Scope the layout guard to ApplySettings; upstream may insert imported-column
# handling between RefreshGridColumnsFromSettings and the undocking branch.
$layoutNeedle = "        if (AreVideoControlsUndocked)`n        {"
if (([regex]::Matches($part, [regex]::Escape($layoutNeedle))).Count -ne 1) { throw 'Player layout anchor changed.' }
$part = $part.Replace($layoutNeedle, @'
        if (preserveCustomPlayer)
        {
            GetVideoPlayerControl()?.ApplyControlsLayout(Se.Settings.Video.ControlsItems);
        }
        else if (AreVideoControlsUndocked)
        {
'@)

$needle = "        if (vp != null)`n        {"
if (([regex]::Matches($part, [regex]::Escape($needle))).Count -ne 1) { throw 'Player refresh anchor changed.' }
$part = $part.Replace($needle, "        if (vp != null && !preserveCustomPlayer)`n        {")
if ($usesSavedLayoutParameter) {
    $part += "        _customPlayerSettingsBaseline = currentPlayerSettings;`n"
} else {
    $part = $part.Replace('        _applyLayoutAndZoomFromSettings = false;', "        _applyLayoutAndZoomFromSettings = false;`n        _customPlayerSettingsBaseline = currentPlayerSettings;")
}
$text = $text.Substring(0, $start) + $part + $text.Substring($end)
Set-Content $path $text -Encoding utf8

$path = 'src/ui/Features/Main/Layout/InitMenu.cs'
$text = (Get-Content $path -Raw).Replace("`r`n", "`n")
$needle = '        menu.Items.Add(menuItemSsaTools);'
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Custom action redistribution anchor changed.' }
$text = $text.Replace($needle, $needle + @'

        vm.DistributeCustomProjectActions(
            menu.Items.OfType<MenuItem>().Single(i => Equals(i.Header, l.Synchronization)),
            menu.Items.OfType<MenuItem>().Single(i => Equals(i.Header, l.Translate)),
            menu.Items.OfType<MenuItem>().Single(i => Equals(i.Header, l.Tools)),
            menu.Items.OfType<MenuItem>().Single(i => Equals(i.Header, l.Options)));
        vm.OrganizeToolsMenu(menuItemTools);
        vm.AddTrackExtractorMenu(menu.Items.OfType<MenuItem>().Single(i => Equals(i.Header, l.Video)));
'@)
$needle = @'
        foreach (var item in menu.Items.OfType<MenuItem>())
        {
            item.InputGesture = GetKeyGesture(availableShortcuts, item.Command);

            foreach (var subItem in item.Items.OfType<MenuItem>())
            {
                subItem.InputGesture = GetKeyGesture(availableShortcuts, subItem.Command);
            }
        }
'@
$needle = $needle.Replace("`r`n", "`n")
if (([regex]::Matches($text, [regex]::Escape($needle))).Count -ne 1) { throw 'Nested menu shortcut anchor changed.' }
$text = $text.Replace($needle, @'
        void Visit(MenuItem item)
        {
            item.InputGesture = GetKeyGesture(availableShortcuts, item.Command);
            foreach (var child in item.Items.OfType<MenuItem>()) Visit(child);
        }

        foreach (var item in menu.Items.OfType<MenuItem>()) Visit(item);
'@)
Set-Content $path $text -Encoding utf8



python "$source/apply-native-guide.py"
if ($LASTEXITCODE -ne 0) { throw 'Native translation guide integration failed.' }

Copy-Item "$source/EpisodeContextDiscovery.cs" 'src/ui/Features/Main/MainHelpers/EpisodeContextDiscovery.cs' -Force
Copy-Item "$source/MainViewModel.EpisodeDiscovery.cs" 'src/ui/Features/Main/MainViewModel.EpisodeDiscovery.cs' -Force
Copy-Item "$source/EpisodeDiscoveryTests.cs" 'tests/UI/Features/Main/EpisodeDiscoveryTests.cs' -Force

# The editor's line-length row is a caption followed by numbers in separate text blocks. With a
# Hebrew caption the row reads right to left inside its own bounds ("אורך שורה: 27 / 30"); the
# editor layout around it keeps its physical direction.
$path = 'src/ui/Logic/SubtitleTextInfoHelper.cs'
$text = Get-Content $path -Raw
# Line-ending agnostic: the runner checks out CRLF.
$pattern = '(SetLabel\(children, ref index, "/ \.\.\.", null\);\r?\n        \})'
if (([regex]::Matches($text, $pattern)).Count -ne 1) { throw 'Line length row anchor changed.' }
$extra = "`n`n        if (Nikse.SubtitleEdit.Features.Main.MainHelpers.ContentTextDirection.HasRightToLeftLetter(Se.Language.Main.SingleLineLength))`n        {`n            panel.FlowDirection = FlowDirection.RightToLeft;`n        }"
$text = [regex]::Replace($text, $pattern, { param($m) $m.Value + $extra })
Set-Content $path $text -Encoding utf8

# Subtitle grid clip mode only (Text and Original columns): a right-to-left line that does not
# fit is cut at its end so its beginning stays visible. Left-to-right lines clip as before; other
# text blocks and the Wrap/Ellipsis modes are untouched.
$path = 'src/ui/Features/Options/Settings/SubtitleGridTextDisplayModeDisplay.cs'
$text = Get-Content $path -Raw
$pattern = '(default: // Clip[\s\S]*?textBlock\.TextTrimming = )TextTrimming\.None;'
if (([regex]::Matches($text, $pattern)).Count -ne 1) { throw 'Grid clip mode anchor changed.' }
$text = [regex]::Replace($text, $pattern, { param($m) $m.Groups[1].Value + 'Nikse.SubtitleEdit.Features.Main.MainHelpers.ContentTextDirection.ClipAtEndTrimming.Instance;' })
Set-Content $path $text -Encoding utf8

# Resolve each message and optional hint independently. Keep the window and button row LTR.
$path = 'src/ui/Features/Shared/MessageBox.cs'
$text = Get-Content $path -Raw
$direction = 'global::Nikse.SubtitleEdit.Logic.ValueConverters.TextToFlowDirectionConverter.GetFlowDirection'
foreach ($pair in @(
    @{ Anchor = '            Text = message,'; Extra = "            FlowDirection = $direction(message)," },
    @{ Anchor = '            var hintBlock = EditorChrome.MakeHint(hint, 12);'; Extra = "            hintBlock.FlowDirection = $direction(hint);" }
)) {
    if ([regex]::Matches($text, [regex]::Escape($pair.Anchor)).Count -ne 1) { throw "Shared message direction anchor changed: $($pair.Anchor)" }
    $text = $text.Replace($pair.Anchor, $pair.Anchor + [Environment]::NewLine + $pair.Extra)
}
Set-Content $path $text -Encoding utf8
