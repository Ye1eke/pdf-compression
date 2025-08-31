set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_status() { echo -e "${GREEN}[INFO]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

get_size() { 
    if stat -c%s "$1" 2>/dev/null; then
        return 0
    elif stat -f%z "$1" 2>/dev/null; then
        return 0
    else
        ls -l "$1" | awk '{print $5}'
    fi
}
format_size() {
    local size=$1
    if [ -n "$size" ] && [ "$size" -gt 0 ]; then
        echo "$(echo "scale=1; $size/1048576" | bc -l)MB"
    else
        echo "0MB"
    fi
}

install_tools() {
    local missing=()
    
    if ! command -v gs >/dev/null 2>&1; then missing+=("ghostscript"); fi
    if ! command -v pdftoppm >/dev/null 2>&1; then missing+=("poppler"); fi
    if ! command -v magick >/dev/null 2>&1 && ! command -v convert >/dev/null 2>&1; then missing+=("imagemagick"); fi
    
    if [ ${#missing[@]} -gt 0 ]; then
        print_status "Installing: ${missing[*]}"
        brew install "${missing[@]}"
    fi
    
    if command -v magick >/dev/null 2>&1; then
        MAGICK_CMD="magick"
    elif command -v convert >/dev/null 2>&1; then
        MAGICK_CMD="convert"
    else
        print_error "ImageMagick not found"
        exit 1
    fi
}

compress_via_images() {
    local input="$1"
    local output="$2"
    local quality="$3"
    local dpi="$4"
    
    local temp_dir=$(mktemp -d)
    local success=false
    
    print_status "Converting PDF to images (quality: $quality, DPI: $dpi)..."
    
    if pdftoppm -jpeg -jpegopt quality="$quality" -r "$dpi" "$input" "$temp_dir/page"; then
        if ls "$temp_dir"/page-*.jpg >/dev/null 2>&1; then
            print_status "Converting images back to PDF..."
            
            if $MAGICK_CMD "$temp_dir"/page-*.jpg -quality "$quality" "$output" 2>/dev/null; then
                success=true
            fi
        fi
    fi
    
    rm -rf "$temp_dir"
    
    if [ "$success" = true ]; then
        return 0
    else
        return 1
    fi
}

compress_pdf() {
    local input="$1"
    local output="$2"
    local target_mb="$3"
    
    local original_size=$(get_size "$input")
    local original_mb=""
    if [ -n "$original_size" ] && [ "$original_size" -gt 0 ]; then
        original_mb=$(echo "scale=1; $original_size/1048576" | bc -l)
    else
        print_error "Could not get file size"
        return 1
    fi
    
    print_status "Original size: $(format_size $original_size)"
    print_status "Target: ${target_mb}MB"
    
    local settings=(
        "70:150"
        "60:120"
        "50:100"
        "40:100"
        "30:90"
        "25:75"
        "20:75"
        "15:60"
        "12:55"
        "10:50"
        "8:45"
        "6:40"
        "5:35"
        "4:30"
        "3:25"
        "2:20"
    )
    
    for setting in "${settings[@]}"; do
        IFS=':' read -r quality dpi <<< "$setting"
        local temp_output=$(mktemp).pdf
        
        if compress_via_images "$input" "$temp_output" "$quality" "$dpi"; then
            local size=$(get_size "$temp_output")
            if [ -n "$size" ] && [ "$size" -gt 0 ]; then
                local size_mb=$(echo "scale=1; $size/1048576" | bc -l)
                
                print_status "Quality $quality, DPI $dpi: $(format_size $size)"
                
                if (( $(echo "$size_mb <= $target_mb" | bc -l) )); then
                    print_status "✅ Target reached! Copying to output..."
                    cp "$temp_output" "$output"
                    rm -f "$temp_output"
                    
                    local ratio=$(echo "scale=1; (1 - $size/$original_size) * 100" | bc -l)
                    print_status "Final size: $(format_size $size) (compression: ${ratio}%)"
                    return 0
                fi
            fi
        fi
        
        rm -f "$temp_output"
    done
    
    print_error "Could not reach target size with acceptable quality"
    return 1
}

gs_extreme() {
    local input="$1"
    local output="$2"
    
    print_status "Trying extreme Ghostscript compression..."
    
    gs -sDEVICE=pdfwrite \
       -dCompatibilityLevel=1.3 \
       -dNOPAUSE -dQUIET -dBATCH \
       -dColorImageResolution=50 \
       -dGrayImageResolution=50 \
       -dMonoImageResolution=75 \
       -dColorImageDownsampleType=/Average \
       -dGrayImageDownsampleType=/Average \
       -dMonoImageDownsampleType=/Average \
       -dDownsampleColorImages=true \
       -dDownsampleGrayImages=true \
       -dDownsampleMonoImages=true \
       -dColorConversionStrategy=/RGB \
       -dProcessColorModel=/DeviceRGB \
       -dOptimize=true \
       -dEmbedAllFonts=false \
       -dSubsetFonts=true \
       -dCompressFonts=true \
       -dDetectDuplicateImages=true \
       -dAutoRotatePages=/None \
       -dPreserveAnnots=false \
       -dPreserveMarkedContent=false \
       -sOutputFile="$output" \
       "$input" >/dev/null 2>&1
}

main() {
    if [ $# -lt 1 ]; then
        echo "Usage: $0 input.pdf [output.pdf] [target_mb]"
        echo "Example: $0 document.pdf small.pdf 5"
        exit 1
    fi
    
    local input="$1"
    local output="${2:-${input%.*}_small.pdf}"
    local target="${3:-5}"
    
    if [ ! -f "$input" ]; then
        print_error "File not found: $input"
        exit 1
    fi
    
    install_tools
    
    print_status "Starting compression..."
    
    if compress_pdf "$input" "$output" "$target"; then
        print_status "Success! Output: $output"
        exit 0
    fi
    
    print_status "Trying fallback method..."
    if gs_extreme "$input" "$output"; then
        local size=$(get_size "$output")
        if [ -n "$size" ] && [ "$size" -gt 0 ]; then
            local size_mb=$(echo "scale=1; $size/1048576" | bc -l)
            print_status "Fallback result: $(format_size $size)"
            
            if (( $(echo "$size_mb <= $target" | bc -l) )); then
                print_status "✅ Target achieved with fallback method!"
            else
                print_status "⚠️  Best effort compression completed"
            fi
        fi
    else
        print_error "All compression methods failed"
        exit 1
    fi
}

main "$@"