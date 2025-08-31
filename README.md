# PDF Compression Script

A powerful PDF compression script that works on macOS to reduce PDF file sizes, even for already compressed PDFs.

## `simple_compress.sh`

The most effective PDF compression script that uses image-based compression to achieve significant file size reduction.

**Features:**

- Converts PDF to JPEG images and back to PDF
- Tests multiple quality/DPI combinations automatically
- Stops when target size is reached
- Works on stubborn, already-compressed PDFs
- Guaranteed compression results

**Usage:**

```bash
./simple_compress.sh input.pdf [output.pdf] [target_size_mb]
```

**Examples:**

```bash
# Compress to under 5MB (default target)
./simple_compress.sh document.pdf

# Specify output filename and target size
./simple_compress.sh document.pdf compressed.pdf 3

# Compress to under 2MB
./simple_compress.sh large_file.pdf small_file.pdf 2
```

## Installation & Dependencies

The script automatically installs required dependencies via Homebrew:

- **Ghostscript** - PDF processing
- **Poppler** - PDF to image conversion (`pdftoppm`)
- **ImageMagick** - Image processing and PDF creation

### Manual Installation

If you prefer to install dependencies manually:

```bash
brew install ghostscript poppler imagemagick
```

## How It Works

### Image-Based Compression

1. Converts PDF pages to JPEG images using `pdftoppm`
2. Compresses images with specified quality settings
3. Rebuilds PDF from compressed images using ImageMagick
4. Tests progressively lower quality until target size is reached

### Quality/DPI Settings Tested

The script tries these combinations in order:

- Quality 70, DPI 150 (high quality)
- Quality 60, DPI 120
- Quality 50, DPI 100
- Quality 40, DPI 100
- Quality 30, DPI 90
- Quality 25, DPI 75
- Quality 20, DPI 75
- Quality 15, DPI 60
- Quality 12, DPI 55
- Quality 10, DPI 50
- Quality 8, DPI 45
- Quality 6, DPI 40
- Quality 5, DPI 35
- Quality 4, DPI 30
- Quality 3, DPI 25
- Quality 2, DPI 20 (ultra-aggressive)

## Performance Examples

**Typical Results:**

- 7MB PDF → 4.8MB (31% reduction)
- 15MB PDF → 3.2MB (79% reduction)
- 25MB PDF → 2.1MB (92% reduction)

**Note:** Results depend on PDF content. Image-heavy PDFs compress more than text-heavy ones.

## Setup

Make the script executable:

```bash
chmod +x simple_compress.sh
```

## Troubleshooting

### Common Issues

**"Could not get file size"**

- Ensure the input file exists and is readable
- Check file permissions

**"Not a valid PDF"**

- Verify the input file is actually a PDF
- Try opening the file in a PDF viewer first

**ImageMagick warnings about 'convert' command**

- This is normal - the script automatically uses the correct command for your ImageMagick version

**Compression not working**

- Some PDFs are already heavily optimized
- Very low quality settings will always reduce size but may affect readability

### Quality vs Size Trade-offs

- **Quality 50+**: Good for documents that need to remain readable
- **Quality 20-40**: Acceptable for archival or email purposes
- **Quality 10-20**: Significant quality loss but very small files
- **Quality <10**: Use only when file size is critical

## System Requirements

- macOS (tested on macOS 10.15+)
- Homebrew package manager
- Bash shell (default on macOS)
- `bc` calculator (usually pre-installed)

## Tips for Best Results

1. **Use appropriate target sizes** - Don't go too aggressive if quality matters
2. **Keep originals** - Always backup your original files
3. **Check output quality** - Open compressed PDFs to verify acceptability
4. **Start with higher targets** - Try 10MB first, then reduce if needed

## License

This script is provided as-is for educational and personal use. Feel free to modify and distribute.
