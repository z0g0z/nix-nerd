#!/usr/bin/env bash
set -e

# nerd-dictation installation script for NixOS
# This script installs nerd-dictation and its dependencies

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$HOME/.local/bin"
VENV_DIR="$HOME/.local/share/nerd-dictation/venv"
MODEL_DIR="$HOME/.local/share/vosk-models"
MODEL_NAME="vosk-model-en-us-daanzu-20200905"
MODEL_PATH="$MODEL_DIR/$MODEL_NAME"
MODEL_URL="https://alphacephei.com/vosk/models/$MODEL_NAME.zip"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "======================================"
echo "nerd-dictation Installation Script"
echo "======================================"
echo ""

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to print status messages
print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

# Check dependencies
echo "Checking dependencies..."
echo ""

MISSING_DEPS=()

# Check for Python 3
if command_exists python3; then
    PYTHON_VERSION=$(python3 --version | cut -d' ' -f2)
    print_status "Python 3 found: $PYTHON_VERSION"
else
    print_error "Python 3 not found"
    MISSING_DEPS+=("python3")
fi

# Check for pip
if command_exists pip3 || python3 -m pip --version >/dev/null 2>&1; then
    print_status "pip found"
else
    print_error "pip not found"
    MISSING_DEPS+=("python3-pip")
fi

# Check for audio recording tool (parec/parecord for PulseAudio, pw-cat for PipeWire)
if command_exists pw-cat; then
    print_status "PipeWire audio tool found (pw-cat)"
elif command_exists parec || command_exists parecord; then
    print_status "PulseAudio audio tool found (parec/parecord)"
elif command_exists pactl; then
    print_status "PulseAudio/PipeWire control found (pactl)"
else
    print_warning "No audio recording tool found (pw-cat/parec/parecord)"
    print_warning "You may need to install pipewire or pulseaudio"
    MISSING_DEPS+=("pipewire OR pulseaudio")
fi

# Check for xdotool (X11) or dotool (Wayland)
if command_exists xdotool; then
    print_status "xdotool found (X11 keyboard input)"
elif command_exists dotool; then
    print_status "dotool found (Wayland keyboard input)"
else
    print_warning "Neither xdotool nor dotool found"
    print_warning "You need one of these for keyboard input simulation"
    MISSING_DEPS+=("xdotool OR dotool")
fi

# Check for wget or curl
if command_exists wget; then
    DOWNLOAD_CMD="wget -O"
    print_status "wget found"
elif command_exists curl; then
    DOWNLOAD_CMD="curl -L -o"
    print_status "curl found"
else
    print_error "Neither wget nor curl found"
    MISSING_DEPS+=("wget OR curl")
fi

# Check for unzip
if command_exists unzip; then
    print_status "unzip found"
else
    print_error "unzip not found"
    MISSING_DEPS+=("unzip")
fi

echo ""

# If missing dependencies, show NixOS instructions
if [ ${#MISSING_DEPS[@]} -gt 0 ]; then
    print_error "Missing dependencies detected!"
    echo ""
    echo "For NixOS, add the following to your configuration.nix:"
    echo ""
    echo "environment.systemPackages = with pkgs; ["
    for dep in "${MISSING_DEPS[@]}"; do
        case "$dep" in
            "python3") echo "  python3" ;;
            "python3-pip") echo "  python3.pkgs.pip" ;;
            "pipewire OR pulseaudio") echo "  pipewire  # pw-cat is included, or use pulseaudio" ;;
            "xdotool OR dotool") echo "  xdotool  # for X11, or dotool for Wayland" ;;
            "wget OR curl") echo "  wget  # or curl" ;;
            "unzip") echo "  unzip" ;;
        esac
    done
    echo "];"
    echo ""
    echo "Then run: sudo nixos-rebuild switch"
    echo ""
    read -p "Do you want to continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Create directories
echo "Creating directories..."
mkdir -p "$INSTALL_DIR"
mkdir -p "$MODEL_DIR"
mkdir -p "$(dirname "$VENV_DIR")"
print_status "Directories created"
echo ""

# Check if virtual environment exists
if [ -d "$VENV_DIR" ]; then
    print_status "Virtual environment already exists at $VENV_DIR"
else
    echo "Creating virtual environment at $VENV_DIR..."
    python3 -m venv "$VENV_DIR"
    print_status "Virtual environment created"
fi
echo ""

# Install Python dependencies
echo "Installing Python dependencies..."
"$VENV_DIR/bin/pip" install --upgrade pip
"$VENV_DIR/bin/pip" install vosk
print_status "Python dependencies installed (vosk)"
echo ""

# Download and extract model if not present
if [ -d "$MODEL_PATH" ]; then
    print_status "Vosk model already exists at $MODEL_PATH"
else
    echo "Downloading Vosk model (this may take a while, ~40MB)..."
    TMP_ZIP="/tmp/$MODEL_NAME.zip"

    if [ -n "$DOWNLOAD_CMD" ]; then
        $DOWNLOAD_CMD "$TMP_ZIP" "$MODEL_URL"
        print_status "Model downloaded"

        echo "Extracting model..."
        unzip -q "$TMP_ZIP" -d "$MODEL_DIR"
        rm "$TMP_ZIP"
        print_status "Model extracted to $MODEL_PATH"
    else
        print_error "Cannot download model: no download tool available"
        exit 1
    fi
fi
echo ""

# Copy scripts
echo "Installing scripts to $INSTALL_DIR..."

# Check if we have the nerd-dictation files
MISSING_SCRIPTS=()
if [ ! -f "$SCRIPT_DIR/nerd-dictation" ]; then
    MISSING_SCRIPTS+=("nerd-dictation")
fi
if [ ! -f "$SCRIPT_DIR/nerd-dictation-wrapper" ]; then
    MISSING_SCRIPTS+=("nerd-dictation-wrapper")
fi

if [ ${#MISSING_SCRIPTS[@]} -gt 0 ]; then
    print_error "Missing required scripts: ${MISSING_SCRIPTS[*]}"
    echo "Please ensure nerd-dictation and nerd-dictation-wrapper are in $SCRIPT_DIR"
    exit 1
fi

cp "$SCRIPT_DIR/nerd-dictation" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/nerd-dictation"
print_status "nerd-dictation installed"

cp "$SCRIPT_DIR/nerd-dictation-wrapper" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/nerd-dictation-wrapper"
print_status "nerd-dictation-wrapper installed"
echo ""

# Create desktop entry for KDE shortcuts
echo "Creating desktop entry for KDE..."
DESKTOP_FILE="$HOME/.local/share/applications/nerd-dictation.desktop"
mkdir -p "$HOME/.local/share/applications"

cat > "$DESKTOP_FILE" << EOF
[Desktop Entry]
Type=Application
Name=NERD Dictation
Comment=Speech to text dictation
Exec=$INSTALL_DIR/nerd-dictation-wrapper toggle
Icon=audio-input-microphone
Terminal=false
Categories=Utility;
EOF

print_status "Desktop entry created at $DESKTOP_FILE"
echo ""

# Final instructions
echo "======================================"
echo "Installation Complete!"
echo "======================================"
echo ""
echo "Scripts installed to: $INSTALL_DIR"
echo "Virtual environment: $VENV_DIR"
echo "Vosk model: $MODEL_PATH"
echo ""
echo "Make sure $INSTALL_DIR is in your PATH:"
echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
echo ""
echo "You can add this to your ~/.bashrc or ~/.zshrc"
echo ""
echo "Usage (recommended - single toggle key):"
echo "  nerd-dictation-wrapper toggle     # Toggle dictation on/off"
echo ""
echo "For KDE Shortcuts:"
echo "  1. Open System Settings → Shortcuts"
echo "  2. Search for 'NERD Dictation' in the applications list"
echo "  3. Click it and set your key (e.g., Meta+D)"
echo "  4. Click Apply"
echo ""
echo "Desktop entry created at: $DESKTOP_FILE"
echo ""
echo "Alternative usage (separate begin/end):"
echo "  nerd-dictation-wrapper begin      # Start dictation"
echo "  nerd-dictation-wrapper end        # Stop dictation"
echo ""
echo "You can also use the raw nerd-dictation command directly:"
echo "  nerd-dictation begin --vosk-model-dir=$MODEL_PATH --simulate-input-tool=XDOTOOL"
echo "  nerd-dictation end"
echo ""
print_status "Installation successful!"
