#!/bin/bash
set -e

# 1. Create basic folders
mkdir -p app/src/main/java/com/myra/ai
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/values

# 2. Paste all the code from setup.sh (If they are not already created)
# Note: Assuming your setup.sh already runs and creates these files.

# 3. Manually download Gradle (Since wrapper is missing)
echo "Downloading Gradle..."
wget https://services.gradle.org/distributions/gradle-8.2-bin.zip -q
unzip -q gradle-8.2-bin.zip

# 4. Build the APK
echo "Building APK..."
./gradle-8.2/bin/gradle assembleDebug --no-daemon

echo "Build Finished!"
