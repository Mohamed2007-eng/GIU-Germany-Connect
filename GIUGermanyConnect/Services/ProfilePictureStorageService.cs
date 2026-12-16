using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;

namespace GIUGermanyConnect.Services;

public sealed class ProfilePictureStorageService(IWebHostEnvironment environment)
{
    private const long MaxPictureSize = 5 * 1024 * 1024;
    private static readonly IReadOnlyDictionary<string, string> AllowedTypes = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        [".jpg"] = "image/jpeg",
        [".jpeg"] = "image/jpeg",
        [".png"] = "image/png",
        [".webp"] = "image/webp"
    };

    public async Task<string?> SaveAsync(IFormFile? file, CancellationToken cancellationToken = default)
    {
        if (file is null) return null;
        if (file.Length == 0) throw new InvalidProfilePictureException("Choose a non-empty image file.");
        if (file.Length > MaxPictureSize) throw new InvalidProfilePictureException("The profile picture must be 5 MB or smaller.");

        var extension = Path.GetExtension(file.FileName);
        if (!AllowedTypes.TryGetValue(extension, out var expectedContentType) || !string.Equals(file.ContentType, expectedContentType, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidProfilePictureException("Only JPG, PNG, and WebP profile pictures are allowed.");
        }

        if (!await HasValidSignatureAsync(file, extension, cancellationToken))
        {
            throw new InvalidProfilePictureException("The uploaded file is not a valid image.");
        }

        var folder = Path.Combine(environment.WebRootPath, "uploads", "profile-pictures");
        Directory.CreateDirectory(folder);
        var fileName = $"{Guid.NewGuid():N}{extension.ToLowerInvariant()}";
        var path = Path.Combine(folder, fileName);
        await using (var stream = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None))
        {
            await file.CopyToAsync(stream, cancellationToken);
        }
        return $"/uploads/profile-pictures/{fileName}";
    }

    public void Delete(string? publicPath)
    {
        if (string.IsNullOrWhiteSpace(publicPath) || !publicPath.StartsWith("/uploads/profile-pictures/", StringComparison.Ordinal)) return;
        var fileName = Path.GetFileName(publicPath);
        var path = Path.Combine(environment.WebRootPath, "uploads", "profile-pictures", fileName);
        if (File.Exists(path)) File.Delete(path);
    }

    private static async Task<bool> HasValidSignatureAsync(IFormFile file, string extension, CancellationToken cancellationToken)
    {
        await using var stream = file.OpenReadStream();
        var header = new byte[12];
        var bytesRead = await stream.ReadAsync(header.AsMemory(0, header.Length), cancellationToken);
        return extension.ToLowerInvariant() switch
        {
            ".jpg" or ".jpeg" => bytesRead >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF,
            ".png" => bytesRead >= 8 && header.AsSpan(0, 8).SequenceEqual(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 }),
            ".webp" => bytesRead >= 12 && header.AsSpan(0, 4).SequenceEqual("RIFF"u8) && header.AsSpan(8, 4).SequenceEqual("WEBP"u8),
            _ => false
        };
    }
}

public sealed class InvalidProfilePictureException(string message) : Exception(message);
