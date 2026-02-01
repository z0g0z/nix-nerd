# Nix-Nerd Installation Guide

Voice dictation for NixOS using nerd-dictation, Vosk, and dotool/xdotool.

## Prerequisites

### NixOS Configuration

Add the following to your `/etc/nixos/configuration.nix`:

#### 1. System Packages

```nix
environment.systemPackages = with pkgs; [
  python3
  python3Packages.pip
  xdotool              # X11 input simulation
  dotool               # Wayland/X11 input simulation
  unzip                # Extract vosk models
  stdenv.cc.cc.lib     # C++ lib for vosk
  pipewire             # For pw-cat audio recording
];
```

#### 2. User Configuration

Add your user to the "input" group (replace `YOUR_USERNAME` with your actual username):

```nix
users.users.YOUR_USERNAME = {
  isNormalUser = true;
  extraGroups = [ "wheel" "networkmanager" "input" ];
  # ... other settings ...
};
```

#### 3. udev Rule for dotool

This allows dotool to access `/dev/uinput` for keyboard input simulation:

```nix
# Allow input group to access /dev/uinput for dotool/dotoold (nerd-dictation)
services.udev.extraRules = ''
  KERNEL=="uinput", GROUP="input", MODE="0660", OPTIONS+="static_node=uinput"
'';
```

#### 4. Rebuild NixOS

After adding the above configuration:

```bash
sudo nixos-rebuild switch
```

**Important:** Log out and log back in after the rebuild for the "input" group membership to take effect.

## Installation

### 1. Clone or Download Files

You need these three files:
- `nerd-dictation` - The main nerd-dictation script
- `nerd-dictation-wrapper` - Wrapper script configured for NixOS/KDE
- `nerd-install.sh` - Installation script

### 2. Run the Installation Script

```bash
cd /path/to/nix-nerd
chmod +x nerd-install.sh
./nerd-install.sh
```

The installation script will:
- Check for all required dependencies
- Create a Python virtual environment at `~/.local/share/nerd-dictation/venv`
- Download the Vosk English model (~40MB) to `~/.local/share/vosk-models/vosk-model-en-us-daanzu-20200905`
- Install the `vosk` Python package
- Copy scripts to `~/.local/bin/`

### 3. Verify Installation

Check that `~/.local/bin` is in your PATH:

```bash
echo $PATH | grep -o "$HOME/.local/bin"
```

If not found, add this to your `~/.bashrc` or `~/.zshrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Then reload your shell or run: `source ~/.bashrc`

## Usage

### Command Line

**Recommended - Toggle mode (single key):**
```bash
nerd-dictation-wrapper toggle     # Toggle dictation on/off
```

**Alternative - Separate begin/end:**
```bash
nerd-dictation-wrapper begin      # Start dictation
nerd-dictation-wrapper end        # Stop dictation
```

### KDE Shortcuts

#### Option 1: Single Toggle Key (Recommended)

First, create a desktop entry file:

```bash
cat > ~/.local/share/applications/nerd-dictation.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=NERD Dictation
Comment=Speech to text dictation
Exec=/home/YOUR_USERNAME/.local/bin/nerd-dictation-wrapper toggle
Icon=audio-input-microphone
Terminal=false
Categories=Utility;
EOF
```

**Note:** Replace `YOUR_USERNAME` with your actual username, or use `$HOME` instead of `/home/YOUR_USERNAME`.


Then set up the keyboard shortcut:
TO
~/.local/bin/nerd-dictation-wrapper toggle
IN
Settings -> Shortcuts -> Add New -> Command or Script

1. Set up the keyboard shortcut name: (e.g., NERD)
2. Command:  ~/.local/bin/nerd-dictation-wrapper toggle
3. Set your preferred key (e.g., Alt+Shift+Z)
4. Click **Apply**

#### Option 2: Separate Begin/End Keys

**Start Dictation:**
- Trigger: Meta+D
- Command: `/home/YOUR_USERNAME/.local/bin/nerd-dictation-wrapper begin`

**Stop Dictation:**
- Trigger: Meta+Shift+D
- Command: `/home/YOUR_USERNAME/.local/bin/nerd-dictation-wrapper end`

## How It Works

- **Wayland/KDE Plasma**: Uses `dotool` for keyboard input, `pw-cat` for audio recording
- **X11**: Can use `xdotool` for keyboard input (configure in wrapper if needed)
- **Model**: Vosk offline speech recognition (no internet required)
- **Audio**: PipeWire audio capture

## Troubleshooting

### "Permission denied" on /dev/uinput

Make sure:
1. You added the udev rule to configuration.nix
2. Ran `sudo nixos-rebuild switch`
3. Logged out and back in (for group membership)
4. Verify with: `groups | grep input`

### "No audio recording tool found"

Make sure PipeWire is installed and running:
```bash
systemctl --user status pipewire
which pw-cat
```

### Dictation not typing text

Check if dotool is working:
```bash
echo "type hello world" | dotool
```

If this fails, check `/dev/uinput` permissions:
```bash
ls -l /dev/uinput
# Should show: crw-rw---- 1 root input
```

### Model download fails

Manually download the model:
```bash
mkdir -p ~/.local/share/vosk-models
cd ~/.local/share/vosk-models
wget https://alphacephei.com/vosk/models/vosk-model-en-us-daanzu-20200905.zip
unzip vosk-model-en-us-daanzu-20200905.zip
```

## Technical Details

### Default Paths

- Virtual environment: `~/.local/share/nerd-dictation/venv`
- Vosk model: `~/.local/share/vosk-models/vosk-model-en-us-daanzu-20200905`
- Scripts: `~/.local/bin/`
- PID file: `/tmp/nerd-dictation.cookie`

### Configuration

The wrapper script (`nerd-dictation-wrapper`) is pre-configured for:
- Input simulation: `DOTOOL` (Wayland compatible)
- Audio input: `PW-CAT` (PipeWire)
- Model: Default Vosk English model

You can modify these settings by editing the wrapper script if needed.

## Credits

- [nerd-dictation](https://github.com/ideasman42/nerd-dictation) by ideasman42
- [Vosk](https://alphacephei.com/vosk/) speech recognition toolkit
- [dotool](https://git.sr.ht/~geb/dotool) for universal input simulation
