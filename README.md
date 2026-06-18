# Mac Migration Toolkit

**One script. Complete Mac migration in 1-2 hours.**

Comprehensive backup and restore solution for macOS with progress indicators and failure-resistant design.

---

## Quick Start

### Before Resetting Your Mac

```bash
cd mac-migration-toolkit
./macbackup.sh
# Choose: 1) Backup
# Upload 'userdata' folder to cloud storage
```

### On Your New Mac

```bash
cd mac-migration-toolkit
# Download your 'userdata' folder here first
./macbackup.sh
# Choose: 2) Restore
# Wait 30-60 minutes
# Done! ✅
```

---

## What This Does

**Automatically backs up and restores:**
- ✅ **100+ applications** (via Homebrew)
- ✅ **Shell configurations** (.zshrc, .bash_profile, etc.)
- ✅ **Git config** (global settings, user info)
- ✅ **SSH keys** (with correct permissions)
- ✅ **AWS credentials** (CLI config)
- ✅ **Docker settings** (Desktop config)
- ✅ **Editor configs** (VS Code, Cursor, Vim)
- ✅ **Development tools** (Claude Code, npm, pip)
- ✅ **Kubernetes config** (kubectl)
- ✅ **GPG keys** (if present)

**Plus:**
- 📊 **Progress indicators** (no more "is it frozen?")
- 🎨 **Color-coded output** (easy to read)
- 🛡️ **Failure-resistant** (won't crash on missing items)
- 👥 **Team-friendly** (safe to share)

---

## Menu Options

```bash
./macbackup.sh
```

Shows interactive menu:
```
1) Backup   - Save your Mac configuration
2) Restore  - Restore to new Mac
3) View     - See what's in backup
4) Clean    - Delete backup data
5) Help     - Show documentation
6) About    - Credits and info
7) Exit
```

---

## Command Line Usage

```bash
./macbackup.sh backup              # Direct backup with pre-flight check
./macbackup.sh backup --dry-run    # Preview what will be backed up (no actual backup)
./macbackup.sh restore             # Direct restore
./macbackup.sh view                # View contents
./macbackup.sh clean               # Delete backup
./macbackup.sh help                # Show help
```

---

## Folder Structure

```
mac-migration-toolkit/
├── macbackup.sh          ← Main script (run this!)
├── userdata/             ← Your backup (auto-created)
│   ├── Brewfile         (All your apps)
│   ├── ssh-config/      (SSH keys)
│   ├── aws-config/      (AWS credentials)
│   ├── claude-config/   (Claude settings)
│   ├── cursor-config/   (Cursor settings)
│   └── ...              (All configs)
├── README.md            ← This file
└── .gitignore           (Protects personal data)
```

---

## What Gets Backed Up?

### ✅ Automatically Backed Up

**Applications & Tools:**
- All Homebrew formulae (CLI tools)
- All Homebrew casks (GUI apps)
- npm global packages (list)
- Python pip packages (list)

**Development Configurations:**
- Shell: .zshrc, .zprofile, .bash_profile, .zshenv
- Git: .gitconfig, .gitignore_global
- SSH: Keys and config (permissions auto-fixed)
- AWS: Credentials and CLI config
- Docker: Desktop settings
- Kubernetes: kubectl config
- GPG keys (if present)

**Editor/IDE Settings:**
- VS Code: Settings, keybindings, extensions
- Cursor: Editor configuration
- Claude Code: All settings
- Vim: .vimrc
- tmux: .tmux.conf

**Other:**
- .config directory (general app configs)
- .npmrc (npm configuration)
- System information

### ⚠️ Backup Separately

These are **NOT** included:
- ~/Documents
- ~/Desktop
- ~/Pictures
- ~/Downloads
- Your code projects
- Time Machine backup

---

## Progress Indicators

### During Backup
```
[1/8] Copying Claude Code config            ✓
[2/8] Copying Cursor config                  ✓
[3/8] Copying AWS config                     ✓
```
- Shows [current/total] for each item
- Color-coded: Blue (progress), Green (✓), Red (✗)

### During Restore
```
⠋ Installing Homebrew packages...
```
- Animated spinner (prevents "frozen" confusion)
- Shows package count and time estimate

### During Clean
```
 ➜ Deleting... [ 67%]
```
- Percentage-based progress bar
- Updates in real-time

---

## New Features (v1.0.0)

### ⚡ Performance & Speed
- **Parallel operations** - Backs up multiple configs simultaneously (4x faster)
- **Optimized copying** - Smart file handling for speed

### 📊 Pre-flight Check & Dry Run
- **Preview before backup** - See exactly what will be backed up
- **Estimated time & size** - Know what to expect
- **Dry run mode** - Test without actually copying files

```bash
./macbackup.sh backup --dry-run
```

Shows:
```
Pre-flight Check:
  ✓ Homebrew: 159 formulae, 3 casks
  ✓ Claude Code: 723 files (21M)
  ✓ SSH keys: 9 files (36K)
  ✗ Docker: Not found
  
  Estimated backup time: 2-5 minutes
  Estimated backup size: ~500 MB
```

### 📈 Detailed Progress & Statistics
- **Real-time progress** - See what's happening during backup
- **Background operation messages** - Never wonder if it's frozen
- **Completion summary** - Detailed statistics after backup

Example summary:
```
Backup Statistics:
  📍 Location:  ~/toolkit/userdata
  📦 Size:      416 MB
  📄 Files:     13,795
  ⏱️  Duration:  45s
  
What was backed up:
  ✓ Homebrew packages (112 items)
  ✓ Claude Code config
  ✓ SSH keys (9 files)
  ✓ AWS credentials
```

---

## Features

### 🛡️ Failure-Resistant
Won't crash if software is missing. Each person gets a backup for their specific setup.

**Example:**
```
✓ AWS config (backed up)
✗ Docker config (not found, skipped)  ← Continues anyway
✓ Git config (backed up)
```

### 🎨 Clean Organization
- Scripts in root folder (shareable)
- Your data in `userdata/` folder (private)
- .gitignore protects sensitive data

### 👥 Team-Friendly
Share the toolkit (without `userdata/`) with your team. Each person gets their own custom backup.

### ⚡ Fast & Easy
- Menu-driven interface
- Clear progress indicators
- Helpful error messages
- One command does everything

---

## Team Distribution

### What to Share

**✅ Share:**
```
mac-migration-toolkit/
├── macbackup.sh          ← Scripts (shareable)
├── README.md             ← Docs (shareable)
└── .gitignore           ← Protection (shareable)
```

**❌ Don't Share:**
```
userdata/                 ← YOUR sensitive data!
├── ssh-config/          (Your SSH keys)
├── aws-config/          (Your AWS credentials)
└── ...                  (Your personal configs)
```

### How Teammates Use It

1. Download the toolkit (without userdata)
2. Run `./macbackup.sh`
3. Choose option 1 (Backup)
4. Their own `userdata/` folder is created
5. Upload to their personal cloud storage

---

## Customization

### Add Your Own Configs

Edit `macbackup.sh` and add:

```bash
# In backup section:
cp -r ~/.your-app "$USERDATA_DIR/your-app-config" 2>/dev/null && \
    print_success "Your App" || print_error "Your App (not found)"

# In restore section:
[ -d "$USERDATA_DIR/your-app-config" ] && \
    cp -r "$USERDATA_DIR/your-app-config" ~/.your-app && \
    print_success "Your App restored"
```

---

## Time Requirements

| Step | Time |
|------|------|
| Backup | 2-5 minutes |
| Upload to cloud | 5-15 minutes |
| Download on new Mac | 5-15 minutes |
| Restore | 30-60 minutes |
| **Total** | **1-2 hours** |

---

## Verification

### After Backup
```bash
./macbackup.sh view
# Or:
ls -lah userdata/
du -sh userdata/
```

### After Restore
```bash
brew list                 # Check Homebrew
git config --list        # Check Git
aws configure list       # Check AWS (if used)
ssh -T git@github.com    # Test SSH (if used)
```

---

## Troubleshooting

### Script won't run
```bash
chmod +x macbackup.sh
```

### No backup found during restore
Make sure `userdata/` folder is in the same directory as `macbackup.sh`.

### Homebrew install fails
Install manually:
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### SSH keys not working
```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_*
chmod 644 ~/.ssh/*.pub
```

---

## Security

**Your userdata/ folder contains sensitive data:**
- SSH private keys
- AWS credentials
- API tokens

**Keep it secure:**
- ✅ Use encrypted cloud storage
- ✅ Don't share with others
- ✅ Delete after migration
- ❌ Don't commit to git (.gitignore protects you)

---

## Support

### In-Script Help
```bash
./macbackup.sh help
# Or choose option 5 from menu
```

### Common Questions

**Q: I don't have Homebrew, will this work?**  
A: Yes! Restore script installs Homebrew automatically.

**Q: I see "not found" for many items, is this bad?**  
A: No! The script backs up what YOU have and skips the rest.

**Q: Will this backup my Documents folder?**  
A: No. You must backup Documents, Pictures, etc. separately.

**Q: How long does restore take?**  
A: 30-60 minutes, depending on packages.

---

## System Requirements

- macOS 10.15+ (Catalina or newer)
- bash 3.2+ or zsh
- Intel and Apple Silicon Macs

---

## Credits

Created by: **Vish** (github.com/vishgupta)  
© 2026

Run `./macbackup.sh` → option 6 "About" to see full credits.

---

## Version

**v1.0.0** - June 2026

---

**Ready to migrate?** Run `./macbackup.sh` 🚀

---

## Smart Exclusions

The backup automatically excludes unnecessary files to keep it fast and small:

**Excluded (will regenerate):**
- Cache directories (`Cache/`, `cache/`, `.cache/`)
- Workspace storage (VS Code/Cursor project caches)
- Log files (`*.log`, `logs/`)
- Temporary files (`tmp/`, `temp/`)
- Binary files (Docker CLI plugins, kubectl binaries)
- AI session databases (Copilot local indexes)
- Extension node_modules
- Java runtimes in extensions

**Included (important settings):**
- Configuration files
- User settings
- Keybindings
- Snippets
- Extension lists (will re-download extensions)
- SSH keys
- Shell configs

**Result:** Backup size reduced from ~3GB to ~100-200MB while keeping all important settings.
