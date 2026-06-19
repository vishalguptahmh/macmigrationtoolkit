#!/bin/bash
# Mac Migration Toolkit - Unified Backup & Restore Script
# Version 1.0
# Created by: Vish (github.com/vishgupta)
# Copyright (c) 2026

VERSION="1.0.0"
AUTHOR="Vish"
AUTHOR_URL="github.com/vishgupta"
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
USERDATA_DIR="$SCRIPT_DIR/userdata"

# Performance settings
PARALLEL_ENABLED=true  # Enable parallel operations for speed
DRY_RUN=false          # Set to true for dry run mode

# Exclusion patterns for cache, binaries, and temporary files
EXCLUDE_PATTERNS=(
    "*/Cache/*"
    "*/cache/*"
    "*/Caches/*"
    "*/.cache/*"
    "*/workspaceStorage/*"
    "*/logs/*"
    "*/log/*"
    "*/*.log"
    "*/tmp/*"
    "*/temp/*"
    "*/.tmp/*"
    "*/extensions/*/node_modules/*"
    "*/cli-plugins/*"
    "*/bin/docker*"
    "*/bin/kubectl*"
    "*/.cursor/extensions/*/jre/*"
    "*/extensions/*/jre/*"
    "*local-index*.db"
    "*copilot*sessions*.db"
    "*chatSessions/*"
    "*/component_crx_cache/*"
    "*statsig-cache.json"
    "*/worker.log"
)

# Colors for better readability
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored messages
print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Function to print header
print_header() {
    clear
    echo "================================================"
    echo "    Mac Migration Toolkit v${VERSION}"
    echo "================================================"
    echo ""
}

# Function to show progress bar
show_progress() {
    local current=$1
    local total=$2
    local width=50
    local percentage=$((current * 100 / total))
    local completed=$((width * current / total))

    printf "\r["
    printf "%${completed}s" | tr ' ' '='
    printf "%$((width - completed))s" | tr ' ' ' '
    printf "] %3d%%" $percentage
}

# Function to show spinner for long operations
show_spinner() {
    local pid=$1
    local message=$2
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0

    while kill -0 $pid 2>/dev/null; do
        i=$(((i + 1) % 10))
        printf "\r\033[0;34m${spin:$i:1}\033[0m $message"
        sleep 0.1
    done
    printf "\r"
}

# Function to copy with progress and exclusions
copy_with_progress() {
    local src=$1
    local dest=$2
    local label=$3

    # Build rsync exclude arguments
    local exclude_args=""
    for pattern in "${EXCLUDE_PATTERNS[@]}"; do
        exclude_args="$exclude_args --exclude='$pattern'"
    done

    if command -v rsync &> /dev/null; then
        eval "rsync -a --info=progress2 $exclude_args '$src' '$dest'" 2>/dev/null | \
        while IFS= read -r line; do
            if [[ $line =~ ([0-9]+)% ]]; then
                printf "\r  \033[0;34m➜\033[0m %-30s [%3s%%]" "$label" "${BASH_REMATCH[1]}"
            fi
        done
        printf "\r"
        print_success "$label"
    else
        # Fallback to cp (no exclusions, but still works)
        cp -r "$src" "$dest" 2>/dev/null && print_success "$label" || print_error "$label (failed)"
    fi
}

# Function to copy with exclusions (no progress bar)
copy_with_exclusions() {
    local src=$1
    local dest=$2

    if command -v rsync &> /dev/null; then
        # Build rsync exclude arguments
        local exclude_args=""
        for pattern in "${EXCLUDE_PATTERNS[@]}"; do
            exclude_args="$exclude_args --exclude='$pattern'"
        done

        mkdir -p "$dest"
        eval "rsync -a $exclude_args '$src/' '$dest/'" 2>/dev/null
        return $?
    else
        # Fallback to cp without exclusions
        mkdir -p "$dest"
        cp -r "$src/." "$dest/" 2>/dev/null
        return $?
    fi
}

# Function to estimate size
estimate_size() {
    local path=$1
    if [ -e "$path" ]; then
        du -sh "$path" 2>/dev/null | cut -f1
    else
        echo "0"
    fi
}

# Function to count files
count_files() {
    local path=$1
    if [ -e "$path" ]; then
        find "$path" -type f 2>/dev/null | wc -l | tr -d ' '
    else
        echo "0"
    fi
}

# Function for pre-flight check
preflight_check() {
    print_header
    echo "Pre-flight Check - Analyzing your Mac..."
    echo ""

    local total_size=0
    local total_files=0
    local found_count=0
    local missing_count=0

    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "What will be backed up:"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    # Check Homebrew
    if command -v brew &> /dev/null; then
        local brew_count=$(brew list --formula | wc -l | tr -d ' ')
        local cask_count=$(brew list --cask 2>/dev/null | wc -l | tr -d ' ')
        print_success "Homebrew: $brew_count formulae, $cask_count casks"
        ((found_count++))
    else
        print_error "Homebrew: Not installed"
        ((missing_count++))
    fi

    # Check configs
    local configs=(
        "~/.claude:Claude Code"
        "~/.cursor:Cursor"
        "~/.aws:AWS CLI"
        "~/.ssh:SSH keys"
        "~/.config:.config"
        "~/.docker:Docker"
        "~/.kube:Kubernetes"
        "~/.gnupg:GPG keys"
    )

    for config in "${configs[@]}"; do
        IFS=':' read -r path label <<< "$config"
        path=$(eval echo $path)

        if [ -e "$path" ]; then
            local size=$(estimate_size "$path")
            local files=$(count_files "$path")
            print_success "$label: $files files ($size)"
            ((found_count++))
        else
            print_error "$label: Not found"
            ((missing_count++))
        fi
    done

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Summary:"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "  Items found:    ${GREEN}$found_count${NC}"
    echo -e "  Items missing:  ${YELLOW}$missing_count${NC}"
    echo ""
    echo -e "  Estimated backup time: ${BLUE}2-5 minutes${NC}"
    echo -e "  Estimated backup size: ${BLUE}~500 MB${NC}"
    echo ""

    read -p "Continue with backup? (yes/no): " confirm
    if [[ "$confirm" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        return 0
    else
        return 1
    fi
}

# Function to show main menu
show_menu() {
    print_header
    echo "Please select an option:"
    echo ""
    echo "  1) Backup - Save current Mac configuration"
    echo "  2) Restore - Restore configuration to this Mac"
    echo "  3) View Backup - Show what's in the backup"
    echo "  4) Clean Backup - Delete backup data"
    echo "  5) Help - Show documentation"
    echo "  6) About - Credits and information"
    echo "  7) Exit"
    echo ""
    echo -n "Enter your choice [1-7]: "
}

# Function to backup configuration
backup_config() {
    # Pre-flight check first
    if ! preflight_check; then
        print_info "Backup cancelled by user"
        read -p "Press Enter to continue..."
        return
    fi

    print_header
    echo "Starting Mac Configuration Backup..."
    echo "Backup location: $USERDATA_DIR"
    echo ""

    local start_time=$(date +%s)
    local backup_stats_file="$USERDATA_DIR/backup-stats.txt"

    # Create userdata directory
    mkdir -p "$USERDATA_DIR"

    # Homebrew packages
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up Homebrew packages..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if command -v brew &> /dev/null; then
        print_info "This may take a moment..."
        brew bundle dump --file="$USERDATA_DIR/Brewfile" --force 2>/dev/null && print_success "Homebrew packages" || print_error "Homebrew dump failed"
    else
        print_error "Homebrew not installed"
        touch "$USERDATA_DIR/Brewfile"
    fi
    echo ""

    # Scan installed applications
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Scanning installed applications..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    # Get all applications from /Applications and ~/Applications
    {
        ls -1 /Applications/*.app 2>/dev/null | sed 's|/Applications/||' | sed 's|.app$||'
        ls -1 ~/Applications/*.app 2>/dev/null | sed 's|.*/Applications/||' | sed 's|.app$||'
    } | sort -u > "$USERDATA_DIR/applications-all.txt"

    # Get Homebrew casks (if Homebrew exists) - extract actual .app names
    if command -v brew &> /dev/null; then
        brew list --cask 2>/dev/null | while read -r cask; do
            brew info --cask "$cask" 2>/dev/null | grep -Eo '.+\.app'
        done | sed 's|.*/||; s|\.app$||' | sort -u > "$USERDATA_DIR/applications-homebrew.txt"
    else
        touch "$USERDATA_DIR/applications-homebrew.txt"
    fi

    # Find manually installed apps (in /Applications but not in Homebrew)
    comm -23 "$USERDATA_DIR/applications-all.txt" \
             "$USERDATA_DIR/applications-homebrew.txt" \
             > "$USERDATA_DIR/applications-manual.txt"

    # Show summary
    local total_apps=$(wc -l < "$USERDATA_DIR/applications-all.txt" | tr -d ' ')
    local homebrew_apps=$(wc -l < "$USERDATA_DIR/applications-homebrew.txt" | tr -d ' ')
    local manual_apps=$(wc -l < "$USERDATA_DIR/applications-manual.txt" | tr -d ' ')

    print_success "Found $total_apps applications"
    print_info "  - $homebrew_apps via Homebrew (will auto-restore)"
    if [ $manual_apps -gt 0 ]; then
        print_warning "  - $manual_apps manual installs (see applications-manual.txt)"
    fi
    echo ""

    # Configuration directories
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up configuration directories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    local configs=(
        "~/.claude:claude-config:Claude Code config"
        "~/.cursor:cursor-config:Cursor config"
        "~/.aws:aws-config:AWS config"
        "~/.ssh:ssh-config:SSH keys & config"
        "~/.config:config:.config directory"
        "~/.docker:docker-config:Docker config"
        "~/.kube:kube-config:Kubernetes config"
        "~/.gnupg:gnupg-backup:GPG keys"
    )

    local total=${#configs[@]}
    local current=0
    local success_count=0
    local failed_count=0

    # Parallel copying for speed (up to 4 at once) with exclusions
    if [ "$PARALLEL_ENABLED" = true ]; then
        print_info "Using parallel operations for faster backup..."
        print_info "Excluding cache, binaries, and temporary files..."
        echo ""

        local pids=()
        for config in "${configs[@]}"; do
            IFS=':' read -r src dest label <<< "$config"
            src=$(eval echo $src)
            ((current++))

            if [ -e "$src" ]; then
                (
                    printf "  \033[0;34m[%d/%d]\033[0m Copying %-30s \033[0;34m⠋\033[0m\n" $current $total "$label"
                    copy_with_exclusions "$src" "$USERDATA_DIR/$dest"
                    if [ $? -eq 0 ]; then
                        printf "\r  \033[0;34m[%d/%d]\033[0m Copying %-30s \033[0;32m✓\033[0m\n" $current $total "$label"
                    else
                        printf "\r  \033[0;34m[%d/%d]\033[0m Copying %-30s \033[0;31m✗\033[0m\n" $current $total "$label"
                    fi
                ) &
                pids+=($!)

                # Limit to 4 parallel operations
                if [ ${#pids[@]} -ge 4 ]; then
                    wait ${pids[0]}
                    pids=("${pids[@]:1}")
                fi
            else
                printf "  \033[0;34m[%d/%d]\033[0m %-30s \033[0;31m✗\033[0m (not found)\n" $current $total "$label"
                ((failed_count++))
            fi
        done

        # Wait for remaining background jobs
        for pid in "${pids[@]}"; do
            wait $pid
        done
    else
        # Sequential copying with exclusions
        print_info "Excluding cache, binaries, and temporary files..."
        echo ""

        for config in "${configs[@]}"; do
            IFS=':' read -r src dest label <<< "$config"
            src=$(eval echo $src)
            ((current++))

            if [ -e "$src" ]; then
                printf "  \033[0;34m[%d/%d]\033[0m Copying %-30s " $current $total "$label"
                if copy_with_exclusions "$src" "$USERDATA_DIR/$dest"; then
                    printf "\033[0;32m✓\033[0m\n"
                    ((success_count++))
                else
                    printf "\033[0;31m✗\033[0m\n"
                    ((failed_count++))
                fi
            else
                printf "  \033[0;34m[%d/%d]\033[0m %-30s \033[0;31m✗\033[0m (not found)\n" $current $total "$label"
                ((failed_count++))
            fi
        done
    fi
    echo ""

    # Shell configs
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up shell configuration..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    cp ~/.zshrc "$USERDATA_DIR/zshrc" 2>/dev/null && print_success ".zshrc" || print_error ".zshrc (not found)"
    cp ~/.zprofile "$USERDATA_DIR/zprofile" 2>/dev/null && print_success ".zprofile" || print_error ".zprofile (not found)"
    cp ~/.bashrc "$USERDATA_DIR/bashrc" 2>/dev/null && print_success ".bashrc" || print_error ".bashrc (not found)"
    cp ~/.bash_profile "$USERDATA_DIR/bash_profile" 2>/dev/null && print_success ".bash_profile" || print_error ".bash_profile (not found)"
    cp ~/.zshenv "$USERDATA_DIR/zshenv" 2>/dev/null && print_success ".zshenv" || print_error ".zshenv (not found)"
    echo ""

    # Git config
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up Git configuration..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    cp ~/.gitconfig "$USERDATA_DIR/gitconfig" 2>/dev/null && print_success ".gitconfig" || print_error ".gitconfig (not found)"
    cp ~/.gitignore_global "$USERDATA_DIR/gitignore_global" 2>/dev/null && print_success ".gitignore_global" || print_error ".gitignore_global (not found)"
    echo ""

    # Other configs
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up other configurations..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    cp ~/.npmrc "$USERDATA_DIR/npmrc" 2>/dev/null && print_success ".npmrc" || print_error ".npmrc (not found)"
    cp ~/.vimrc "$USERDATA_DIR/vimrc" 2>/dev/null && print_success ".vimrc" || print_error ".vimrc (not found)"
    cp ~/.tmux.conf "$USERDATA_DIR/tmux.conf" 2>/dev/null && print_success ".tmux.conf" || print_error ".tmux.conf (not found)"
    cp ~/.netrc "$USERDATA_DIR/netrc" 2>/dev/null && print_success ".netrc" || print_error ".netrc (not found)"
    echo ""

    # VS Code settings (with exclusions)
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backing up editor settings..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if [ -d ~/Library/Application\ Support/Code/User ]; then
        copy_with_exclusions ~/Library/Application\ Support/Code/User "$USERDATA_DIR/vscode-user" && print_success "VS Code settings (excluding cache)" || print_error "VS Code backup failed"
    else
        print_error "VS Code (not installed)"
    fi
    echo ""

    # Package lists
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Exporting package managers..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    npm list -g --depth=0 > "$USERDATA_DIR/npm-global-packages.txt" 2>/dev/null && print_success "npm packages" || print_error "npm (not found)"
    pip3 list --format=freeze > "$USERDATA_DIR/python-packages.txt" 2>/dev/null && print_success "Python packages" || print_error "pip3 (not found)"
    echo ""

    # System info
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Saving system information..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    {
        echo "Backup Date: $(date)"
        echo "macOS Version:"
        sw_vers
        echo ""
        echo "Shell: $SHELL"
        echo "Homebrew: $(which brew 2>/dev/null || echo 'Not installed')"
        echo ""
        echo "Backup Location: $USERDATA_DIR"
    } > "$USERDATA_DIR/system-info.txt"
    print_success "System information saved"
    echo ""

    # Summary with statistics
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local backup_size=$(du -sh "$USERDATA_DIR" 2>/dev/null | cut -f1)
    local total_files=$(find "$USERDATA_DIR" -type f 2>/dev/null | wc -l | tr -d ' ')

    echo "================================================"
    echo "Backup Complete! ✅"
    echo "================================================"
    echo ""

    # Detailed statistics
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backup Statistics"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  📍 Location:     $USERDATA_DIR"
    echo "  📦 Size:         $backup_size"
    echo "  📄 Files:        $total_files"
    echo "  ⏱️  Duration:     ${duration}s"
    echo ""

    # Save stats to file
    {
        echo "Backup Date: $(date)"
        echo "Backup Size: $backup_size"
        echo "Total Files: $total_files"
        echo "Duration: ${duration}s"
        echo ""
        echo "System Info:"
        sw_vers
    } > "$backup_stats_file"

    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "What was backed up:"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    # Show what was actually backed up
    [ -d "$USERDATA_DIR/claude-config" ] && echo "  ✓ Claude Code config"
    [ -d "$USERDATA_DIR/cursor-config" ] && echo "  ✓ Cursor config"
    [ -d "$USERDATA_DIR/aws-config" ] && echo "  ✓ AWS credentials"
    [ -d "$USERDATA_DIR/ssh-config" ] && echo "  ✓ SSH keys ($(find "$USERDATA_DIR/ssh-config" -type f 2>/dev/null | wc -l | tr -d ' ') files)"
    [ -d "$USERDATA_DIR/docker-config" ] && echo "  ✓ Docker config"
    [ -d "$USERDATA_DIR/config" ] && echo "  ✓ .config directory"
    [ -f "$USERDATA_DIR/zshrc" ] && echo "  ✓ Shell configs"
    [ -f "$USERDATA_DIR/gitconfig" ] && echo "  ✓ Git config"
    [ -f "$USERDATA_DIR/Brewfile" ] && echo "  ✓ Homebrew packages ($(wc -l < "$USERDATA_DIR/Brewfile" | tr -d ' ') items)"

    # Show manual applications if any exist
    if [ -f "$USERDATA_DIR/applications-manual.txt" ] && [ -s "$USERDATA_DIR/applications-manual.txt" ]; then
        local manual_count=$(wc -l < "$USERDATA_DIR/applications-manual.txt" | tr -d ' ')
        echo "  ⚠ Manual apps detected ($manual_count - see applications-manual.txt)"
    fi

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_warning "Next steps:"
    echo "  1. Upload 'userdata' folder to cloud storage"
    echo "  2. Backup ~/Documents, ~/Pictures separately"
    echo "  3. Create Time Machine backup"
    echo ""
    print_success "Backup report saved: $backup_stats_file"
    echo ""

    read -p "Press Enter to continue..."
}

# Function to restore configuration
restore_config() {
    print_header

    # Check if backup exists
    if [ ! -d "$USERDATA_DIR" ]; then
        print_error "No backup found at: $USERDATA_DIR"
        echo ""
        print_info "Please ensure you have downloaded your backup folder"
        print_info "and are running this script from the correct directory."
        echo ""
        read -p "Press Enter to continue..."
        return
    fi

    # Resumable restore state
    RESTORE_STATE_DIR="$USERDATA_DIR/.restore-state"
    mkdir -p "$RESTORE_STATE_DIR"

    phase_done() { [ -f "$RESTORE_STATE_DIR/$1" ]; }
    mark_phase_done() { touch "$RESTORE_STATE_DIR/$1"; }

    # Pick correct source: handle legacy nested layout (backup_subdir/<nested>) or flat
    restore_source() {
        local backup_subdir=$1 nested=$2
        if [ -d "$backup_subdir/$nested" ]; then echo "$backup_subdir/$nested"; else echo "$backup_subdir"; fi
    }

    echo "Starting Mac Configuration Restore..."
    echo "Restoring from: $USERDATA_DIR"
    echo ""

    print_warning "This will restore configurations to your home directory."
    echo -n "Continue? (yes/no): "
    read -r confirm

    if [[ ! "$confirm" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        print_info "Restore cancelled"
        read -p "Press Enter to continue..."
        return
    fi

    echo ""

    # Check and install Homebrew
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Checking Homebrew..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "homebrew"; then
        print_success "Homebrew already installed (skipped)"
    elif ! command -v brew &> /dev/null; then
        print_info "Homebrew not found. Installing..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Add Homebrew to PATH for Apple Silicon
        if [[ $(uname -m) == 'arm64' ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi
        print_success "Homebrew installed"
        mark_phase_done "homebrew"
    else
        print_success "Homebrew already installed"
        mark_phase_done "homebrew"
    fi
    echo ""

    # Check and install Git (required for brew bundle)
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Checking Git..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "git"; then
        print_success "Git already installed (skipped)"
    elif ! command -v git &> /dev/null; then
        print_info "Git not found. Installing via Homebrew..."
        if brew install git; then
            print_success "Git installed"
            mark_phase_done "git"
        else
            print_error "Git installation failed"
        fi
    else
        print_success "Git already installed"
        mark_phase_done "git"
    fi
    echo ""

    # Install Homebrew packages
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Installing Homebrew packages..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "homebrew-packages"; then
        print_success "Homebrew packages already installed (skipped)"
        echo ""
    elif [ -f "$USERDATA_DIR/Brewfile" ] && [ -s "$USERDATA_DIR/Brewfile" ]; then
        # Count installable entries for progress tracking
        local total=$(grep -cE '^(tap|brew|cask|vscode|npm) ' "$USERDATA_DIR/Brewfile")
        print_info "Installing $total items (this may take 30-60 minutes)..."
        print_warning "Some GUI apps (casks) need your admin password."
        print_info "You'll be asked once now so installation won't pause later."
        echo ""

        # Prime sudo once, then keep the credential cache warm in the background
        sudo -v
        ( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) &
        local sudo_keepalive_pid=$!

        # Prevent the Mac from sleeping during the long install
        caffeinate -dimsu &
        local caffeinate_pid=$!

        # Install each package one-by-one with progress
        local i=0 failed=0
        : > /tmp/brew-install.log
        
        while IFS= read -r line <&3; do
            # Skip blank lines and comments
            [[ -z "$line" || "$line" == \#* ]] && continue
            
            # Extract type and name
            local kind=${line%% *}
            case "$kind" in
                tap|brew|cask|vscode|npm) ;;
                *) continue ;;
            esac
            
            local name=$(printf '%s' "$line" | sed -E 's/^[a-z]+ "([^"]+)".*/\1/')
            i=$((i+1))
            
            # Process based on type
            case "$kind" in
                tap)
                    if brew tap | grep -qx "$name" 2>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;32m(already added)\033[0m\n" "$i" "$total" "$kind" "$name"
                    else
                        printf "  \033[0;34m[%d/%d]\033[0m Installing %s: %s\n" "$i" "$total" "$kind" "$name"
                        # Extract optional URL for custom taps
                        local tap_url=$(printf '%s' "$line" | sed -E 's/^tap "[^"]+" *, *"([^"]+)".*/\1/')
                        if [[ "$tap_url" != "$line" && "$tap_url" != "$name" ]]; then
                            brew tap "$name" "$tap_url" 2>&1 | tee -a /tmp/brew-install.log
                        else
                            brew tap "$name" 2>&1 | tee -a /tmp/brew-install.log
                        fi
                        if [ ${PIPESTATUS[0]} -eq 0 ]; then
                            print_success "  installed: $name"
                        else
                            print_warning "  failed: $name"
                            ((failed++))
                        fi
                    fi
                    ;;
                brew)
                    if brew list --versions "$name" &>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;32m(already installed)\033[0m\n" "$i" "$total" "$kind" "$name"
                    else
                        printf "  \033[0;34m[%d/%d]\033[0m Installing %s: %s\n" "$i" "$total" "$kind" "$name"
                        brew install "$name" 2>&1 | tee -a /tmp/brew-install.log
                        if [ ${PIPESTATUS[0]} -eq 0 ]; then
                            print_success "  installed: $name"
                        else
                            print_warning "  failed: $name"
                            ((failed++))
                        fi
                    fi
                    ;;
                cask)
                    if brew list --cask "$name" &>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;32m(already installed)\033[0m\n" "$i" "$total" "$kind" "$name"
                    else
                        printf "  \033[0;34m[%d/%d]\033[0m Installing %s: %s\n" "$i" "$total" "$kind" "$name"
                        brew install --cask "$name" 2>&1 | tee -a /tmp/brew-install.log
                        if [ ${PIPESTATUS[0]} -eq 0 ]; then
                            print_success "  installed: $name"
                        else
                            print_warning "  failed: $name"
                            ((failed++))
                        fi
                    fi
                    ;;
                vscode)
                    if ! command -v code &>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;33m(skipped - code CLI not found)\033[0m\n" "$i" "$total" "$kind" "$name"
                    elif code --list-extensions 2>/dev/null | grep -qix "$name"; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;32m(already installed)\033[0m\n" "$i" "$total" "$kind" "$name"
                    else
                        printf "  \033[0;34m[%d/%d]\033[0m Installing %s: %s\n" "$i" "$total" "$kind" "$name"
                        code --install-extension "$name" 2>&1 | tee -a /tmp/brew-install.log
                        if [ ${PIPESTATUS[0]} -eq 0 ]; then
                            print_success "  installed: $name"
                        else
                            print_warning "  failed: $name"
                            ((failed++))
                        fi
                    fi
                    ;;
                npm)
                    if ! command -v npm &>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;33m(skipped - npm not found)\033[0m\n" "$i" "$total" "$kind" "$name"
                    elif npm ls -g "$name" &>/dev/null; then
                        printf "  \033[0;34m[%d/%d]\033[0m %s: %s \033[0;32m(already installed)\033[0m\n" "$i" "$total" "$kind" "$name"
                    else
                        printf "  \033[0;34m[%d/%d]\033[0m Installing %s: %s\n" "$i" "$total" "$kind" "$name"
                        npm install -g "$name" 2>&1 | tee -a /tmp/brew-install.log
                        if [ ${PIPESTATUS[0]} -eq 0 ]; then
                            print_success "  installed: $name"
                        else
                            print_warning "  failed: $name"
                            ((failed++))
                        fi
                    fi
                    ;;
            esac
        done 3< "$USERDATA_DIR/Brewfile"

        # Stop sleep prevention and sudo keep-alive
        kill "$caffeinate_pid" 2>/dev/null
        kill "$sudo_keepalive_pid" 2>/dev/null
        sudo -k

        echo ""
        if [ "$failed" -eq 0 ]; then
            print_success "All $total items processed successfully"
            mark_phase_done "homebrew-packages"
        else
            print_warning "$failed item(s) failed - re-run restore to retry (installed items are skipped). See /tmp/brew-install.log"
        fi
    else
        print_error "Brewfile not found or empty"
    fi
    echo ""

    # Restore configuration directories
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Restoring configuration directories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    if phase_done "config-dirs"; then
        print_success "Configuration directories already restored (skipped)"
    else
        if [ -d "$USERDATA_DIR/claude-config" ]; then
            src=$(restore_source "$USERDATA_DIR/claude-config" ".claude")
            mkdir -p ~/.claude && cp -r "$src/." ~/.claude/ && print_success "Claude config restored"
        fi
        
        if [ -d "$USERDATA_DIR/cursor-config" ]; then
            src=$(restore_source "$USERDATA_DIR/cursor-config" ".cursor")
            mkdir -p ~/.cursor && cp -r "$src/." ~/.cursor/ && print_success "Cursor config restored"
        fi
        
        if [ -d "$USERDATA_DIR/aws-config" ]; then
            src=$(restore_source "$USERDATA_DIR/aws-config" ".aws")
            mkdir -p ~/.aws && cp -r "$src/." ~/.aws/ && print_success "AWS config restored"
        fi

        if [ -d "$USERDATA_DIR/ssh-config" ]; then
            src=$(restore_source "$USERDATA_DIR/ssh-config" ".ssh")
            mkdir -p ~/.ssh && cp -r "$src/." ~/.ssh/
            chmod 700 ~/.ssh
            chmod 600 ~/.ssh/id_* 2>/dev/null
            chmod 644 ~/.ssh/*.pub 2>/dev/null
            print_success "SSH config restored (permissions fixed)"
        fi

        if [ -d "$USERDATA_DIR/config" ]; then
            src=$(restore_source "$USERDATA_DIR/config" ".config")
            mkdir -p ~/.config && cp -r "$src/." ~/.config/ && print_success ".config directory restored"
        fi
        
        if [ -d "$USERDATA_DIR/docker-config" ]; then
            src=$(restore_source "$USERDATA_DIR/docker-config" ".docker")
            mkdir -p ~/.docker && cp -r "$src/." ~/.docker/ && print_success "Docker config restored"
        fi

        if [ -d "$USERDATA_DIR/kube-config" ]; then
            src=$(restore_source "$USERDATA_DIR/kube-config" ".kube")
            mkdir -p ~/.kube && cp -r "$src/." ~/.kube/
            chmod 600 ~/.kube/config 2>/dev/null
            print_success "Kubernetes config restored"
        fi

        if [ -d "$USERDATA_DIR/gnupg-backup" ]; then
            src=$(restore_source "$USERDATA_DIR/gnupg-backup" ".gnupg")
            mkdir -p ~/.gnupg && cp -r "$src/." ~/.gnupg/
            chmod 700 ~/.gnupg
            chmod 600 ~/.gnupg/*.gpg 2>/dev/null
            print_success "GPG keys restored"
        fi
        
        mark_phase_done "config-dirs"
    fi
    echo ""

    # Restore shell configs
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Restoring shell configuration..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "shell-configs"; then
        print_success "Shell configuration already restored (skipped)"
    else
        [ -f "$USERDATA_DIR/zshrc" ] && cp "$USERDATA_DIR/zshrc" ~/.zshrc && print_success ".zshrc restored"
        [ -f "$USERDATA_DIR/zprofile" ] && cp "$USERDATA_DIR/zprofile" ~/.zprofile && print_success ".zprofile restored"
        [ -f "$USERDATA_DIR/bashrc" ] && cp "$USERDATA_DIR/bashrc" ~/.bashrc && print_success ".bashrc restored"
        [ -f "$USERDATA_DIR/bash_profile" ] && cp "$USERDATA_DIR/bash_profile" ~/.bash_profile && print_success ".bash_profile restored"
        [ -f "$USERDATA_DIR/zshenv" ] && cp "$USERDATA_DIR/zshenv" ~/.zshenv && print_success ".zshenv restored"
        mark_phase_done "shell-configs"
    fi
    echo ""

    # Restore Git config
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Restoring Git configuration..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "git-config"; then
        print_success "Git configuration already restored (skipped)"
    else
        [ -f "$USERDATA_DIR/gitconfig" ] && cp "$USERDATA_DIR/gitconfig" ~/.gitconfig && print_success ".gitconfig restored"
        [ -f "$USERDATA_DIR/gitignore_global" ] && cp "$USERDATA_DIR/gitignore_global" ~/.gitignore_global && print_success ".gitignore_global restored"
        mark_phase_done "git-config"
    fi
    echo ""

    # Restore other configs
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Restoring other configurations..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if phase_done "other-configs"; then
        print_success "Other configurations already restored (skipped)"
    else
        [ -f "$USERDATA_DIR/npmrc" ] && cp "$USERDATA_DIR/npmrc" ~/.npmrc && print_success ".npmrc restored"
        [ -f "$USERDATA_DIR/vimrc" ] && cp "$USERDATA_DIR/vimrc" ~/.vimrc && print_success ".vimrc restored"
        [ -f "$USERDATA_DIR/tmux.conf" ] && cp "$USERDATA_DIR/tmux.conf" ~/.tmux.conf && print_success ".tmux.conf restored"
        [ -f "$USERDATA_DIR/netrc" ] && cp "$USERDATA_DIR/netrc" ~/.netrc && chmod 600 ~/.netrc && print_success ".netrc restored"
        mark_phase_done "other-configs"
    fi
    echo ""

    # Restore VS Code
    if phase_done "vscode"; then
        print_success "VS Code settings already restored (skipped)"
        echo ""
    elif [ -d "$USERDATA_DIR/vscode-user" ]; then
        src=$(restore_source "$USERDATA_DIR/vscode-user" "User")
        mkdir -p ~/Library/Application\ Support/Code/User
        cp -r "$src/." ~/Library/Application\ Support/Code/User/
        print_success "VS Code settings restored"
        mark_phase_done "vscode"
        echo ""
    fi

    # Summary
    echo "================================================"
    echo "Restore Complete! ✅"
    echo "================================================"
    echo ""
    print_warning "Next steps:"
    echo "  1. Restart your terminal"
    echo "  2. Verify installations:"
    echo "     - brew list"
    echo "     - git config --list"
    echo "     - aws configure list (if you use AWS)"
    echo "     - ssh -T git@github.com (if you use GitHub)"
    echo ""

    if [ -f "$USERDATA_DIR/npm-global-packages.txt" ]; then
        print_info "To restore npm packages: cat $USERDATA_DIR/npm-global-packages.txt"
    fi

    if [ -f "$USERDATA_DIR/python-packages.txt" ]; then
        print_info "To restore Python packages: pip3 install -r $USERDATA_DIR/python-packages.txt"
    fi

    # Show manual applications that need reinstalling
    if [ -f "$USERDATA_DIR/applications-manual.txt" ] && [ -s "$USERDATA_DIR/applications-manual.txt" ]; then
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        print_warning "Manual Application Reinstall Required:"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "These apps were manually installed on your old Mac."
        echo "You need to download and install them again:"
        echo ""
        
        cat "$USERDATA_DIR/applications-manual.txt" | while read -r app; do
            echo "  ⚠ $app"
        done
        
        echo ""
        print_info "Full list saved: $USERDATA_DIR/applications-manual.txt"
    fi
    echo ""

    read -p "Press Enter to continue..."
}

# Function to view backup contents
view_backup() {
    print_header
    echo "Backup Contents"
    echo ""

    if [ ! -d "$USERDATA_DIR" ]; then
        print_error "No backup found at: $USERDATA_DIR"
        echo ""
        read -p "Press Enter to continue..."
        return
    fi

    echo "Location: $USERDATA_DIR"
    echo "Size: $(du -sh "$USERDATA_DIR" 2>/dev/null | cut -f1)"
    echo ""

    if [ -f "$USERDATA_DIR/system-info.txt" ]; then
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "System Information"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        cat "$USERDATA_DIR/system-info.txt"
        echo ""
    fi

    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Backup Contents"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    # Check what's backed up
    [ -f "$USERDATA_DIR/Brewfile" ] && print_success "Homebrew packages ($(wc -l < "$USERDATA_DIR/Brewfile" | tr -d ' ') items)"
    
    # Show application details
    if [ -f "$USERDATA_DIR/applications-all.txt" ]; then
        local total_apps=$(wc -l < "$USERDATA_DIR/applications-all.txt" | tr -d ' ')
        local homebrew_apps=$(wc -l < "$USERDATA_DIR/applications-homebrew.txt" 2>/dev/null | tr -d ' ')
        local manual_apps=$(wc -l < "$USERDATA_DIR/applications-manual.txt" 2>/dev/null | tr -d ' ')
        
        # Default to 0 if empty
        homebrew_apps=${homebrew_apps:-0}
        manual_apps=${manual_apps:-0}
        
        print_success "Applications: $total_apps total"
        [ "$homebrew_apps" -gt 0 ] && echo "    - $homebrew_apps via Homebrew (auto-restore)"
        [ "$manual_apps" -gt 0 ] && echo "    - $manual_apps manual installs (manual reinstall needed)"
    fi
    
    [ -d "$USERDATA_DIR/claude-config" ] && print_success "Claude config"
    [ -d "$USERDATA_DIR/cursor-config" ] && print_success "Cursor config"
    [ -d "$USERDATA_DIR/aws-config" ] && print_success "AWS config"
    [ -d "$USERDATA_DIR/ssh-config" ] && print_success "SSH config"
    [ -d "$USERDATA_DIR/config" ] && print_success ".config directory"
    [ -d "$USERDATA_DIR/docker-config" ] && print_success "Docker config"
    [ -d "$USERDATA_DIR/kube-config" ] && print_success "Kubernetes config"
    [ -d "$USERDATA_DIR/gnupg-backup" ] && print_success "GPG keys"
    [ -f "$USERDATA_DIR/zshrc" ] && print_success ".zshrc"
    [ -f "$USERDATA_DIR/zprofile" ] && print_success ".zprofile"
    [ -f "$USERDATA_DIR/bashrc" ] && print_success ".bashrc"
    [ -f "$USERDATA_DIR/bash_profile" ] && print_success ".bash_profile"
    [ -f "$USERDATA_DIR/gitconfig" ] && print_success ".gitconfig"
    [ -d "$USERDATA_DIR/vscode-user" ] && print_success "VS Code settings"
    [ -f "$USERDATA_DIR/npm-global-packages.txt" ] && print_success "npm packages list"
    [ -f "$USERDATA_DIR/python-packages.txt" ] && print_success "Python packages list"

    echo ""
    echo "Total files: $(find "$USERDATA_DIR" -type f | wc -l | tr -d ' ')"
    echo "Total directories: $(find "$USERDATA_DIR" -type d | wc -l | tr -d ' ')"
    echo ""

    read -p "Press Enter to continue..."
}

# Function to clean backup
clean_backup() {
    print_header
    echo "Clean Backup Data"
    echo ""

    if [ ! -d "$USERDATA_DIR" ]; then
        print_info "No backup found. Nothing to clean."
        echo ""
        read -p "Press Enter to continue..."
        return
    fi

    print_warning "This will DELETE all backup data in:"
    echo "$USERDATA_DIR"
    echo ""
    echo "Backup size: $(du -sh "$USERDATA_DIR" 2>/dev/null | cut -f1)"
    echo ""
    print_error "This action cannot be undone!"
    echo ""
    echo -n "Are you sure? Type 'DELETE' to confirm: "
    read -r confirm

    if [ "$confirm" = "DELETE" ]; then
        echo ""
        print_info "Deleting backup data..."

        # Count files for progress
        local total_files=$(find "$USERDATA_DIR" -type f 2>/dev/null | wc -l | tr -d ' ')
        local deleted=0

        # Delete with progress
        find "$USERDATA_DIR" -type f 2>/dev/null | while read -r file; do
            rm -f "$file" 2>/dev/null
            ((deleted++))
            if [ $((deleted % 100)) -eq 0 ]; then
                local percent=$((deleted * 100 / total_files))
                printf "\r  \033[0;34m➜\033[0m Deleting... [%3d%%]" $percent
            fi
        done

        # Remove directories
        rm -rf "$USERDATA_DIR" 2>/dev/null
        printf "\r"
        print_success "Backup data deleted ($total_files files removed)"
    else
        print_info "Clean cancelled"
    fi
    echo ""

    read -p "Press Enter to continue..."
}

# Function to show help
show_help() {
    print_header
    echo "Mac Migration Toolkit - Help"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Quick Start"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "Before resetting your Mac:"
    echo "  1. Run: ./macbackup.sh"
    echo "  2. Choose option 1 (Backup)"
    echo "  3. Upload 'userdata' folder to cloud storage"
    echo "  4. Also backup ~/Documents, ~/Pictures separately"
    echo ""
    echo "On your new Mac:"
    echo "  1. Download this toolkit with your 'userdata' folder"
    echo "  2. Run: ./macbackup.sh"
    echo "  3. Choose option 2 (Restore)"
    echo "  4. Wait 30-60 minutes for completion"
    echo "  5. Restart terminal"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "What Gets Backed Up"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  ✓ All Homebrew packages (CLI tools & GUI apps)"
    echo "  ✓ Shell configs (.zshrc, .bash_profile, etc.)"
    echo "  ✓ Git configuration"
    echo "  ✓ SSH keys and config"
    echo "  ✓ AWS credentials"
    echo "  ✓ Docker settings"
    echo "  ✓ VS Code/Cursor settings"
    echo "  ✓ Claude Code config"
    echo "  ✓ npm & Python package lists"
    echo "  ✓ And more..."
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Documentation Files"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    if [ -f "$SCRIPT_DIR/README.md" ]; then
        echo "  • README.md - Full documentation"
    fi
    if [ -f "$SCRIPT_DIR/migration-guide.md" ]; then
        echo "  • migration-guide.md - Step-by-step guide"
    fi
    if [ -f "$SCRIPT_DIR/BACKUP-CHECKLIST.md" ]; then
        echo "  • BACKUP-CHECKLIST.md - What's covered"
    fi
    if [ -f "$SCRIPT_DIR/TEAM-DISTRIBUTION.md" ]; then
        echo "  • TEAM-DISTRIBUTION.md - Team distribution guide"
    fi
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Support"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "Homebrew: https://docs.brew.sh"
    echo "macOS Migration: https://support.apple.com/mac-migration"
    echo ""

    read -p "Press Enter to continue..."
}

# Function to show about/credits
show_about() {
    print_header
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "              About & Credits"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  Mac Migration Toolkit v${VERSION}"
    echo ""
    echo "  A comprehensive backup and restore solution"
    echo "  for macOS that makes laptop migrations easy."
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Created by"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "     ██╗   ██╗██╗███████╗██╗  ██╗"
    echo "     ██║   ██║██║██╔════╝██║  ██║"
    echo "     ██║   ██║██║███████╗███████║"
    echo "     ╚██╗ ██╔╝██║╚════██║██╔══██║"
    echo "      ╚████╔╝ ██║███████║██║  ██║"
    echo "       ╚═══╝  ╚═╝╚══════╝╚═╝  ╚═╝"
    echo ""
    echo "  ${AUTHOR}"
    echo "  ${AUTHOR_URL}"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Features"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  ✓ Automated Homebrew backup & restore"
    echo "  ✓ All configuration files preserved"
    echo "  ✓ SSH keys & AWS credentials included"
    echo "  ✓ Developer tools & IDE settings"
    echo "  ✓ Progress indicators for long operations"
    echo "  ✓ Failure-resistant (won't crash on missing items)"
    echo "  ✓ Team-friendly distribution"
    echo "  ✓ Clean separation of scripts and data"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  License"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  Free to use, modify, and distribute"
    echo "  © 2026 ${AUTHOR}"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "  Thank you for using Mac Migration Toolkit!"
    echo ""
    echo "  If this saved you time, consider:"
    echo "  • Sharing it with your team"
    echo "  • Contributing improvements"
    echo "  • Providing feedback"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    read -p "Press Enter to continue..."
}

# Main program loop
main() {
    while true; do
        show_menu
        read -r choice

        case $choice in
            1)
                backup_config
                ;;
            2)
                restore_config
                ;;
            3)
                view_backup
                ;;
            4)
                clean_backup
                ;;
            5)
                show_help
                ;;
            6)
                show_about
                ;;
            7)
                print_header
                echo "Thank you for using Mac Migration Toolkit!"
                echo ""
                exit 0
                ;;
            *)
                print_header
                print_error "Invalid option. Please choose 1-7."
                echo ""
                read -p "Press Enter to continue..."
                ;;
        esac
    done
}

# Check if script is being run with a command line argument
if [ $# -gt 0 ]; then
    case $1 in
        backup|--backup|-b)
            # Check for dry-run flag
            if [[ "$2" == "--dry-run" ]] || [[ "$2" == "-d" ]]; then
                DRY_RUN=true
                preflight_check
            else
                backup_config
            fi
            exit 0
            ;;
        restore|--restore|-r)
            restore_config
            exit 0
            ;;
        view|--view|-v)
            view_backup
            exit 0
            ;;
        clean|--clean|-c)
            clean_backup
            exit 0
            ;;
        help|--help|-h)
            show_help
            exit 0
            ;;
        *)
            echo "Usage: $0 [backup|restore|view|clean|help]"
            echo ""
            echo "Options:"
            echo "  backup --dry-run    Pre-flight check without backing up"
            exit 1
            ;;
    esac
fi

# Run main menu
main
