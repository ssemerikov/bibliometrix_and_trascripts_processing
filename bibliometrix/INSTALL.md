# Installation Instructions

## Step 1: Install R

### Option A: System Installation (Recommended)
```bash
sudo apt-get update
sudo apt-get install -y r-base r-base-dev

# Install system dependencies for R packages
sudo apt-get install -y \
  libcurl4-openssl-dev \
  libssl-dev \
  libxml2-dev \
  libfontconfig1-dev \
  libharfbuzz-dev \
  libfribidi-dev \
  libfreetype6-dev \
  libpng-dev \
  libtiff5-dev \
  libjpeg-dev \
  libgit2-dev
```

### Option B: Conda Installation (Alternative)
```bash
conda create -n bibliometrix r-base r-essentials
conda activate bibliometrix
```

## Step 2: Verify R Installation
```bash
R --version
# Should show R version 4.x or higher
```

## Step 3: Run Setup Script
Once R is installed, run the package installation script:
```bash
cd /home/cc/claude_code/bibliometrix
Rscript R/00_setup.R
```

This will install all required R packages (~30-40 packages).

## Step 4: Run Analysis
```bash
Rscript main.R
```

## Troubleshooting

### If R package installation fails:
- Check internet connection
- Ensure system dependencies are installed
- Try installing packages individually in R console

### If Ukrainian text doesn't display:
- Install font: `sudo apt-get install fonts-dejavu`
- Or use: `sudo apt-get install ttf-mscorefonts-installer`

### If memory issues occur:
- Increase R memory limit in config.R
- Process data in smaller batches
