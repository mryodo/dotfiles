# macOS Kitty Configuration

My kitty terminal configuration optimized for macOS, with support for both Apple Silicon and Intel processors.

## Installation

```bash
# Backup existing configuration if present
test -d ~/.config/kitty && mv ~/.config/kitty ~/.config/kitty.bak

# Clone the repository
git clone https://github.com/y37y/kitty-macos.git ~/.config/kitty
```

## Features

- Optimized for macOS with native Command key support
- JetBrainsMono Nerd Font integration
- Custom split layouts and window management
- Comprehensive keyboard shortcuts
- Theme support via current-theme.conf

## Configuration Details

### Font Settings
- Font: JetBrainsMono Nerd Font Mono
- Font size: 14
- Cell height: 110%

### Window Management
- Split layout enabled by default
- Titlebar-only window decorations
- Tab bar positioned at top
- Window size memory

### Key Bindings

#### Window Navigation
- `alt+h`: Move to left window
- `alt+l`: Move to right window
- `alt+k`: Move to window above
- `alt+j`: Move to window below
- `cmd+d`: Close window

#### Tab Management
- `cmd+right/left`: Next/previous tab
- `cmd+shift+h/l`: Previous/next tab
- `cmd+[1-9]`: Switch to specific tab

#### Split Management
- `alt+v`: Vertical split
- `alt+s`: Horizontal split

### macOS Specific
- Option key acts as Alt
- Hidden window title
- Native clipboard integration
- Command key optimization

## Files
- `kitty.conf`: Main configuration with settings and keybindings
- `current-theme.conf`: Color scheme configuration

## Performance
- Optimized scrollback (2000 lines)
- GPU-accelerated rendering
- Efficient cursor settings
```

