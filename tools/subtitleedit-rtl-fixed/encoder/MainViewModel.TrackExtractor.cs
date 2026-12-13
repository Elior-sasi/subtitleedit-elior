using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using Avalonia.Automation;
using Avalonia.Controls;
using Avalonia.Layout;
using Avalonia.Media;
using Avalonia.Platform.Storage;
using Nikse.SubtitleEdit.Logic.Media;

namespace Nikse.SubtitleEdit.Features.Main;

public partial class MainViewModel
{
    internal void AddTrackExtractorMenu(MenuItem video)
    {
        const string caption = "מחלץ רצועות…";
        var item = new MenuItem { Name = "CustomTrackExtractorMenuItem", Header = MenuCaption(caption),
            FlowDirection = FlowDirection.LeftToRight };
        AutomationProperties.SetName(item, caption);
        item.Click += async (_, _) =>
        {
            try { await OpenTrackExtractor(); }
            catch (Exception) { ShowStatus("לא ניתן לפתוח את מחלץ הרצועות.", 8000); }
        };
        video.Items.Insert(1, item);
    }

    private async Task OpenTrackExtractor()
    {
        if (Window == null || !await RequireFfmpegOk()) return;
        var ffmpeg = FfmpegHelper.GetFfmpegLocation();
        await ProjectDialog("מחלץ רצועות", (panel, dialog) =>
        {
            var rows = new StackPanel { Spacing = 5 };
            var source = Label("לא נבחר קובץ.");
            var results = Label("");
            var selected = new List<(TrackExtractor.Track Track, CheckBox Selection)>();
            string? input = null;
            (long Length, DateTime LastWrite) stamp = default;
            CancellationTokenSource? running = null;
            var closed = false;
            dialog.Closed += (_, _) => { closed = true; running?.Cancel(); };

            static (long, DateTime) SourceStamp(string path)
            {
                var file = new FileInfo(path);
                return (file.Length, file.LastWriteTimeUtc);
            }

            panel.Children.Add(Label("בחר קובץ וסמן רצועות לחילוץ. שמע ווידאו נשמרים בנפרד בלי קידוד מחדש. הקובץ המקורי נשאר כפי שהוא."));
            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 8 };
            var browse = new Button { Name = "TrackExtractorBrowse", Content = "בחר קובץ…" };
            var extract = new Button { Name = "TrackExtractorExtract", Content = "חלץ לתיקייה…", IsEnabled = false };
            var cancel = new Button { Name = "TrackExtractorCancel", Content = "בטל פעולה", IsEnabled = false };
            actions.Children.Add(browse); actions.Children.Add(extract); actions.Children.Add(cancel);
            panel.Children.Add(actions);
            panel.Children.Add(source);
            panel.Children.Add(results);
            panel.Children.Add(rows);

            void Refresh()
            {
                browse.IsEnabled = running == null;
                cancel.IsEnabled = running != null && !running.IsCancellationRequested;
                rows.IsEnabled = running == null;
                extract.IsEnabled = running == null && input != null && selected.Any(row => row.Selection.IsChecked == true);
            }

            async Task Perform(Func<CancellationToken, Task> work)
            {
                if (running != null || closed) return;
                using var operation = new CancellationTokenSource();
                running = operation;
                Refresh();
                try { await work(operation.Token); }
                catch (OperationCanceledException) { if (!closed) results.Text += "\nהפעולה בוטלה. קבצים שחולצו בהצלחה נשארו בתיקיית היעד."; }
                catch (IOException error) { if (!closed) results.Text = error.Message; }
                catch (Exception) { if (!closed) results.Text = "הפעולה נכשלה. בדוק ש־FFmpeg זמין ושיש גישה לקובץ ולתיקיית היעד."; }
                finally { running = null; if (!closed) Refresh(); }
            }

            cancel.Click += (_, _) => { running?.Cancel(); Refresh(); };
            browse.Click += async (_, _) => await Perform(async token =>
            {
                var files = await dialog.StorageProvider.OpenFilePickerAsync(new FilePickerOpenOptions
                {
                    Title = "בחר קובץ מדיה",
                    AllowMultiple = false,
                    FileTypeFilter = new[] { new FilePickerFileType("MKV, MP4, MOV, WebM")
                        { Patterns = new[] { "*.mkv", "*.mp4", "*.mov", "*.webm", "*.m4v" } } },
                });
                token.ThrowIfCancellationRequested();
                if (files.FirstOrDefault()?.Path is not { IsFile: true } path) return;
                input = null;
                selected.Clear(); rows.Children.Clear();
                source.Text = Path.GetFileName(path.LocalPath);
                results.Text = "קורא את הרצועות…";
                var before = SourceStamp(path.LocalPath);
                var tracks = await TrackExtractor.Probe(ffmpeg, path.LocalPath, token);
                if (SourceStamp(path.LocalPath) != before)
                    throw new IOException("קובץ המקור השתנה. בחר אותו מחדש.");
                input = path.LocalPath;
                stamp = before;
                foreach (var track in tracks)
                {
                    var kind = track.Kind switch { "Audio" => "שמע", "Subtitle" => "כתוביות", "Attachment" => "פונט מצורף", _ => "וידאו" };
                    var language = track.Language == "" ? "ללא תג שפה" : track.Language;
                    var details = $"{kind} #{track.Index} · {language} · {track.Codec} → {track.Extension}";
                    if (track.Default) details += " · ברירת מחדל";
                    if (track.ConvertsText) details += " · המרת טקסט ל־SRT ללא עיצוב";
                    var selection = new CheckBox { Content = Label(details) };
                    AutomationProperties.SetName(selection, details);
                    selection.IsCheckedChanged += (_, _) => Refresh();
                    rows.Children.Add(selection);
                    selected.Add((track, selection));
                }
                results.Text = tracks.Count == 0 ? "לא נמצאו רצועות נתמכות." : $"נמצאו {tracks.Count} רצועות. סמן מה לחלץ.";
            });

            extract.Click += async (_, _) => await Perform(async token =>
            {
                if (input is not { } file) return;
                var tracks = selected.Where(row => row.Selection.IsChecked == true).Select(row => row.Track).ToArray();
                if (tracks.Length == 0) return;
                var folders = await dialog.StorageProvider.OpenFolderPickerAsync(new FolderPickerOpenOptions
                    { Title = "בחר תיקייה לשמירת הרצועות", AllowMultiple = false });
                token.ThrowIfCancellationRequested();
                if (folders.FirstOrDefault()?.Path is not { IsFile: true } folder) return;
                var outcomes = new List<string>();
                for (var i = 0; i < tracks.Length; i++)
                {
                    token.ThrowIfCancellationRequested();
                    if (SourceStamp(file) != stamp)
                        throw new IOException("קובץ המקור השתנה. בחר אותו מחדש; קבצים שכבר חולצו נשמרו.");
                    results.Text = $"מחלץ {i + 1} מתוך {tracks.Length}…" + "\n" + string.Join("\n", outcomes);
                    try
                    {
                        var output = await TrackExtractor.Extract(ffmpeg, file, folder.LocalPath, tracks[i], token);
                        outcomes.Add("נשמר: " + Path.GetFileName(output));
                    }
                    catch (IOException error) { outcomes.Add(error.Message); }
                }

                if (!closed) results.Text = "סיום חילוץ\n" + string.Join("\n", outcomes);
            });
        });
    }
}
