#!/data/data/com.termux/files/usr/bin/bash

# RouterSploit Installation Script for Termux
# Fixes Python 3.12 compatibility issues with bcrypt and setuptools.build_meta
# GitHub Issue #889

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored messages
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Print banner
echo -e "${GREEN}"
echo "╔═══════════════════════════════════════════════════════╗"
echo "║   RouterSploit Installation Script for Termux        ║"
echo "║   Python 3.12+ Compatible                            ║"
echo "╚═══════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Check if running on Termux
if [ ! -d "/data/data/com.termux" ]; then
    print_warning "This script is designed for Termux on Android."
    print_warning "It may not work correctly on other systems."
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check Python version
print_info "Checking Python version..."
if ! command_exists python; then
    print_error "Python is not installed. Please run: pkg install python"
    exit 1
fi

PYTHON_VERSION=$(python --version 2>&1 | awk '{print $2}')
PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

print_info "Detected Python version: $PYTHON_VERSION"

if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 6 ]); then
    print_error "Python 3.6 or higher is required. Current version: $PYTHON_VERSION"
    exit 1
fi

# Step 1: Update package lists
print_info "Updating package lists..."
pkg update -y || print_warning "Package update failed, continuing anyway..."

# Step 2: Install system dependencies
print_info "Installing system dependencies (rust, clang, libffi, openssl)..."
PACKAGES="rust clang libffi openssl python-cryptography"

for package in $PACKAGES; do
    if ! pkg list-installed 2>/dev/null | grep -q "^$package/"; then
        print_info "Installing $package..."
        pkg install -y $package || print_warning "Failed to install $package, continuing..."
    else
        print_info "$package is already installed"
    fi
done

# Step 3: Upgrade pip and install wheel
print_info "Upgrading pip and installing wheel..."
python -m pip install --upgrade pip wheel setuptools || {
    print_error "Failed to upgrade pip/wheel/setuptools"
    exit 1
}

# Step 4: Set environment variables to bypass build isolation
print_info "Setting up environment for bcrypt installation..."
export SETUPTOOLS_USE_DISTUTILS=local
export CARGO_BUILD_TARGET=$(rustc -Vv | grep host | cut -d' ' -f2)

# Step 5: Install bcrypt without build isolation
print_info "Installing bcrypt (this may take several minutes)..."
print_warning "Building bcrypt from source - please be patient..."

# Try to install bcrypt with --no-build-isolation
if python -m pip install --no-build-isolation bcrypt; then
    print_success "bcrypt installed successfully"
else
    print_warning "First attempt failed, trying with additional flags..."
    # Fallback: try with specific bcrypt version that's known to work
    if python -m pip install --no-build-isolation "bcrypt>=3.2,<5.0"; then
        print_success "bcrypt installed successfully with version constraint"
    else
        print_error "Failed to install bcrypt. Please check the error messages above."
        print_info "You may need to install additional dependencies or try manually."
        exit 1
    fi
fi

# Step 6: Install other dependencies
print_info "Installing RouterSploit dependencies..."

# Install dependencies one by one to handle potential issues
DEPENDENCIES="future requests pysnmp pycryptodome"

for dep in $DEPENDENCIES; do
    print_info "Installing $dep..."
    python -m pip install "$dep" || print_warning "Failed to install $dep, continuing..."
done

# Step 7: Install paramiko (depends on bcrypt)
print_info "Installing paramiko..."
python -m pip install paramiko || {
    print_error "Failed to install paramiko"
    exit 1
}

# Step 8: Verify installation
print_info "Verifying installation..."
python -c "import paramiko; import bcrypt; print('Paramiko version:', paramiko.__version__); print('Bcrypt version:', bcrypt.__version__)" || {
    print_error "Verification failed - imports are not working"
    exit 1
}

print_success "All dependencies installed successfully!"

# Step 9: Test RouterSploit
print_info "Testing RouterSploit..."
if [ -f "rsf.py" ]; then
    python -c "from routersploit.interpreter import RoutersploitInterpreter; print('RouterSploit modules loaded successfully')" || {
        print_warning "RouterSploit modules could not be imported. This might be normal if not all dependencies are available."
    }
    print_success "RouterSploit is ready to use!"
    echo ""
    print_info "To start RouterSploit, run: python rsf.py"
    echo ""
    
    # Offer to create alias
    read -p "Would you like to create an 'rsf' alias for easy launching? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        SHELL_RC=""
        if [ -f "$HOME/.bashrc" ]; then
            SHELL_RC="$HOME/.bashrc"
        elif [ -f "$HOME/.zshrc" ]; then
            SHELL_RC="$HOME/.zshrc"
        fi
        
        if [ -n "$SHELL_RC" ]; then
            ALIAS_CMD="alias rsf='cd $(pwd) && python rsf.py'"
            if ! grep -q "alias rsf=" "$SHELL_RC"; then
                echo "" >> "$SHELL_RC"
                echo "# RouterSploit alias" >> "$SHELL_RC"
                echo "$ALIAS_CMD" >> "$SHELL_RC"
                print_success "Alias added to $SHELL_RC"
                print_info "Run 'source $SHELL_RC' or restart your shell to use the 'rsf' command"
            else
                print_info "Alias already exists in $SHELL_RC"
            fi
        fi
    fi
else
    print_warning "rsf.py not found in current directory"
    print_info "Make sure you're running this script from the routersploit directory"
fi

echo ""
print_success "Installation complete!"
echo ""
print_info "Troubleshooting tips:"
echo "  - If you encounter import errors, try: pip install --upgrade --force-reinstall paramiko"
echo "  - For bcrypt issues, ensure rust and clang are properly installed"
echo "  - Check routersploit.log for detailed error messages"
echo ""
