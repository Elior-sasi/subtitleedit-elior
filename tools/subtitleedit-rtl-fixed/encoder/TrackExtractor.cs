using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace Nikse.SubtitleEdit.Logic.Media;

internal static class TrackExtractor
{
    private const string InputFormats = "matroska,webm,mov,mp4,m4a,3gp,3g2,mj2";
    private const string NoOutputMessage = "At least one output file must be specified";
    private const int MaxLogLength = 1024 * 1024;
    private static readonly Regex Header = new(
        @"^  Stream #0:(?<index>[0-9]+)(?:\[[^\]\r\n]*\])?(?:\((?<lang>[a-zA-Z0-9-]{1,35})\))?: (?<kind>Audio|Video|Subtitle|Attachment): (?<codec>[a-zA-Z0-9_]+)(?<details>[^\r\n]*)",
        RegexOptions.Multiline | RegexOptions.CultureInvariant);

    internal sealed record Track(int Index, string Kind, string Codec, string Language, bool Default)
    {
        internal string? Extension => (Kind, Codec) switch
        {
            ("Attachment", "ttf") => ".ttf",
            ("Attachment", "otf") => ".otf",
            ("Attachment", _) => null,
            ("Audio", _) => ".mka",
            ("Video", _) => ".mkv",
            ("Subtitle", "subrip" or "mov_text") => ".srt",
            ("Subtitle", "ass" or "ssa") => ".ass",
            ("Subtitle", "webvtt") => ".vtt",
            ("Subtitle", "hdmv_pgs_subtitle") => ".sup",
            ("Subtitle", _) => ".mks",
            _ => null,
        };

        internal bool ConvertsText => Kind == "Subtitle" && Codec == "mov_text";
    }

    internal static async Task<IReadOnlyList<Track>> Probe(string ffmpeg, string input, CancellationToken token)
    {
        input = LocalFile(input);
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
        timeout.CancelAfter(TimeSpan.FromSeconds(30));
        string log;
        try
        {
            (_, log) = await Run(ffmpeg, new[] { "-hide_banner", "-nostdin", "-protocol_whitelist", "file,crypto",
                "-format_whitelist", InputFormats, "-i", input }, timeout.Token);
        }
        catch (OperationCanceledException) when (!token.IsCancellationRequested)
        {
            throw new IOException("קריאת הרצועות לא הסתיימה בזמן.");
        }

        if (!log.TrimEnd().EndsWith(NoOutputMessage, StringComparison.Ordinal))
            throw new IOException("לא ניתן לקרוא את הקובץ. יש לבחור קובץ MKV, MP4, MOV או WebM תקין.");

        return Header.Matches(log).Cast<Match>()
            .Where(m => !m.Groups["details"].Value.Contains("(attached pic)", StringComparison.Ordinal))
            .Select(m => int.TryParse(m.Groups["index"].Value, NumberStyles.None, CultureInfo.InvariantCulture, out var index)
                ? new Track(index, m.Groups["kind"].Value, m.Groups["codec"].Value, m.Groups["lang"].Value,
                    m.Groups["details"].Value.Contains("(default)", StringComparison.Ordinal))
                : null)
            .OfType<Track>()
            .Where(t => t.Extension != null)
            .DistinctBy(t => t.Index)
            .ToArray();
    }

    internal static async Task<string> Extract(string ffmpeg, string input, string folder, Track track, CancellationToken token)
    {
        input = LocalFile(input);
        folder = Path.GetFullPath(folder);
        if (!Directory.Exists(folder) || track.Index < 0 || track.Extension is not { } extension)
            throw new IOException("תיקיית היעד או הרצועה אינן זמינות.");

        var stem = Path.GetFileNameWithoutExtension(input);
        if (stem.Length > 64)
            stem = stem[..(char.IsHighSurrogate(stem[63]) ? 63 : 64)];
        var index = track.Index.ToString(CultureInfo.InvariantCulture);
        var basename = $"{stem}-track-{index}";
        token.ThrowIfCancellationRequested();
        var staging = Directory.CreateDirectory(Path.Combine(folder, ".subkit-" + Guid.NewGuid().ToString("N"))).FullName;
        var partial = Path.Combine(staging, "track" + extension);
        try
        {
            var args = new List<string> { "-hide_banner", "-nostdin", "-loglevel", "error", "-n",
                "-protocol_whitelist", "file,crypto", "-format_whitelist", InputFormats };
            var attachment = track.Kind == "Attachment";
            if (attachment)
                args.AddRange(new[] { "-dump_attachment:" + index, partial, "-i", input });
            else
                args.AddRange(new[] { "-copyts", "-start_at_zero", "-i", input, "-map", "0:" + index,
                    "-map_metadata:g", "-1", "-map_chapters", "-1", "-c", track.ConvertsText ? "srt" : "copy",
                    "-avoid_negative_ts", "disabled" });
            if (!attachment)
            {
                if (extension == ".mks") args.AddRange(new[] { "-f", "matroska" });
                args.Add(partial);
            }

            var (exitCode, log) = await Run(ffmpeg, args, token);
            // FFmpeg extracts attachments while opening the input, before requiring a normal output.
            var extracted = attachment ? log.Trim().Equals(NoOutputMessage, StringComparison.Ordinal) : exitCode == 0;
            if (!extracted || !File.Exists(partial) || new FileInfo(partial).Length == 0)
                throw new IOException($"לא ניתן לחלץ רצועה {index} ({track.Codec}) בפורמט {extension}.");

            for (var suffix = 0; suffix < 10000; suffix++)
            {
                token.ThrowIfCancellationRequested();
                var path = Path.Combine(folder, basename + (suffix == 0 ? "" : $"-{suffix + 1}") + extension);
                try
                {
                    File.Move(partial, path);
                    return path;
                }
                catch (IOException) when (File.Exists(path) || Directory.Exists(path))
                {
                    // The file may have appeared during extraction; never replace it.
                }
            }

            throw new IOException("לא נמצא שם פנוי לקובץ שחולץ.");
        }
        finally
        {
            try { File.Delete(partial); Directory.Delete(staging); }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException) { }
        }
    }

    private static string LocalFile(string input)
    {
        var path = Path.GetFullPath(input);
        if (!File.Exists(path))
            throw new FileNotFoundException("קובץ המקור אינו זמין.");
        return path;
    }

    private static async Task<(int ExitCode, string Log)> Run(string ffmpeg, IEnumerable<string> arguments, CancellationToken token)
    {
        token.ThrowIfCancellationRequested();
        var info = new ProcessStartInfo(ffmpeg)
        {
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardError = true,
            StandardErrorEncoding = Encoding.UTF8
        };
        foreach (var argument in arguments)
            info.ArgumentList.Add(argument);

        using var process = Process.Start(info) ?? throw new IOException("לא ניתן להפעיל את FFmpeg.");
        var log = ReadLog(process.StandardError);
        try
        {
            await process.WaitForExitAsync(token);
            var result = await log;
            token.ThrowIfCancellationRequested();
            return (process.ExitCode, result);
        }
        catch (OperationCanceledException)
        {
            try { process.Kill(entireProcessTree: true); }
            catch (InvalidOperationException) { }
            await process.WaitForExitAsync();
            await log;
            throw;
        }
    }

    private static async Task<string> ReadLog(StreamReader input)
    {
        var buffer = new char[4096];
        var result = new StringBuilder();
        int count;
        while ((count = await input.ReadAsync(buffer.AsMemory())) > 0)
        {
            var remaining = MaxLogLength - result.Length;
            if (remaining > 0)
                result.Append(buffer, 0, Math.Min(count, remaining));
        }

        if (result.Length == MaxLogLength)
            throw new IOException("FFmpeg החזיר רשימת רצועות או שגיאות גדולה מדי.");
        return result.ToString();
    }
}
