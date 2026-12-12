using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using Nikse.SubtitleEdit.Logic.Media;

namespace UITests.Features.Video;

public class TrackExtractorTests
{
    [Fact]
    public async Task MkvExtractsOnlySelectedTracksAndKeepsExistingFilesAndSource()
    {
        var dir = Directory.CreateTempSubdirectory("subkit-tracks-");
        try
        {
            await File.WriteAllTextAsync(Path.Combine(dir.FullName, "english.srt"), "1\n00:00:00,500 --> 00:00:01,250\nSelected track\n");
            byte[] font = { 0, 1, 0, 0, 7, 8, 9, 10 };
            await File.WriteAllBytesAsync(Path.Combine(dir.FullName, "font.ttf"), font);
            const string file = "פרק & source.mkv";
            await Command(dir, "ffmpeg", "-f", "lavfi", "-i", "color=size=64x64:duration=2", "-f", "lavfi", "-i",
                "sine=frequency=330:duration=2", "-f", "lavfi", "-i", "sine=frequency=660:duration=2",
                "-i", "english.srt", "-map", "0:v", "-map", "1:a", "-map", "2:a", "-map", "3:s", "-c:v", "mpeg4",
                "-c:a", "aac", "-c:s", "srt", "-metadata:s:a:0", "language=jpn", "-metadata:s:a:0", "title=Japanese",
                "-metadata:s:a:1", "language=eng", "-metadata:s:a:1", "title=English", "-disposition:a:0", "0",
                "-disposition:a:1", "default", "-attach", "font.ttf", "-metadata:s:t:0", "mimetype=application/x-truetype-font", file);
            var input = Path.Combine(dir.FullName, file);
            var before = await File.ReadAllBytesAsync(input);
            var tracks = await TrackExtractor.Probe("ffmpeg", input, CancellationToken.None);
            Assert.Equal(new[] { 0, 1, 2, 3, 4 }, tracks.Select(t => t.Index));
            Assert.Equal("jpn", tracks[1].Language);
            Assert.False(tracks[1].Default);
            Assert.Equal("eng", tracks[2].Language);
            Assert.True(tracks[2].Default);

            var output = dir.CreateSubdirectory("out");
            var collision = Path.Combine(output.FullName, "פרק & source-track-2.mka");
            await File.WriteAllTextAsync(collision, "existing file");
            var audio = await TrackExtractor.Extract("ffmpeg", input, output.FullName, tracks[2], CancellationToken.None);
            Assert.NotEqual(collision, audio);
            Assert.Equal("existing file", await File.ReadAllTextAsync(collision));
            using var metadata = JsonDocument.Parse(await Command(dir, "ffprobe", "-v", "error", "-show_streams", "-of", "json", audio));
            var stream = Assert.Single(metadata.RootElement.GetProperty("streams").EnumerateArray().ToArray());
            Assert.Equal("aac", stream.GetProperty("codec_name").GetString());
            Assert.Equal("eng", stream.GetProperty("tags").GetProperty("language").GetString());

            var srt = await TrackExtractor.Extract("ffmpeg", input, output.FullName, tracks[3], CancellationToken.None);
            Assert.Contains("Selected track", await File.ReadAllTextAsync(srt));
            var attachment = await TrackExtractor.Extract("ffmpeg", input, output.FullName, tracks[4], CancellationToken.None);
            Assert.EndsWith(".ttf", attachment);
            Assert.Equal(font, await File.ReadAllBytesAsync(attachment));

            await Assert.ThrowsAnyAsync<OperationCanceledException>(() =>
                TrackExtractor.Extract("ffmpeg", input, output.FullName, tracks[1], new CancellationToken(true)));
            await Assert.ThrowsAsync<IOException>(() =>
                TrackExtractor.Extract("ffmpeg", input, output.FullName, tracks[1] with { Index = 999 }, CancellationToken.None));
            Assert.Equal(4, output.GetFiles().Length);
            Assert.Empty(output.GetDirectories());
            Assert.Equal(before, await File.ReadAllBytesAsync(input));
        }
        finally { dir.Delete(recursive: true); }
    }

    [Fact]
    public async Task Mp4MovTextConvertsFromTheSelectedStreamToReadableSrt()
    {
        var dir = Directory.CreateTempSubdirectory("subkit-tracks-");
        try
        {
            await File.WriteAllTextAsync(Path.Combine(dir.FullName, "source.srt"), "1\n00:00:00,500 --> 00:00:01,250\nHello\n");
            await Command(dir, "ffmpeg", "-f", "lavfi", "-i", "color=size=64x64:duration=2", "-i", "source.srt",
                "-map", "0:v", "-map", "1:s", "-c:v", "mpeg4", "-c:s", "mov_text", "-metadata:s:s:0", "language=eng", "film.mp4");
            var input = Path.Combine(dir.FullName, "film.mp4");
            var tracks = await TrackExtractor.Probe("ffmpeg", input, CancellationToken.None);
            var subtitle = Assert.Single(tracks.Where(t => t.Kind == "Subtitle"));
            Assert.Equal(1, subtitle.Index);
            Assert.True(subtitle.ConvertsText);
            var path = await TrackExtractor.Extract("ffmpeg", input, dir.FullName, subtitle, CancellationToken.None);
            var text = await File.ReadAllTextAsync(path);
            Assert.Contains("00:00:00,500 --> 00:00:01,250", text);
            Assert.Contains("Hello", text);
        }
        finally { dir.Delete(recursive: true); }
    }

    private static async Task<string> Command(DirectoryInfo dir, string command, params string[] args)
    {
        var start = new ProcessStartInfo(command) { WorkingDirectory = dir.FullName, UseShellExecute = false,
            RedirectStandardOutput = true, RedirectStandardError = true };
        foreach (var arg in args) start.ArgumentList.Add(arg);
        using var process = Process.Start(start)!;
        var stdout = process.StandardOutput.ReadToEndAsync();
        var stderr = process.StandardError.ReadToEndAsync();
        await process.WaitForExitAsync();
        Assert.True(process.ExitCode == 0, await stderr);
        return await stdout;
    }
}
