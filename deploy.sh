#!/usr/bin/env bash

# ==============================================================================
# Notester App - Fastlane & Build CI/CD Deployment Script
# ==============================================================================

set -e

# Terminal Colors
RED='\030[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_DIR="$SCRIPT_DIR/android"
PUBSPEC_PATH="$SCRIPT_DIR/pubspec.yaml"
DEFAULT_APP_ID="1:309719741864:android:8253ace7ecb7c9425d999d"

print_header() {
  clear
  echo -e "${CYAN}${BOLD}"
  echo "======================================================================"
  echo "                 NOTESTER APP - CI/CD DEPLOYMENT                      "
  echo "======================================================================"
  echo -e "${NC}"
}

get_current_version() {
  if [ -f "$PUBSPEC_PATH" ]; then
    grep "^version:" "$PUBSPEC_PATH" | awk '{print $2}'
  else
    echo "Unknown"
  fi
}

check_fastlane_dependencies() {
  echo -e "${BLUE}Checking Fastlane installation and plugins...${NC}"
  if ! command -v fastlane &> /dev/null; then
    echo -e "${YELLOW}Fastlane is not installed globally. Installing gem dependencies...${NC}"
    (cd "$ANDROID_DIR" && bundle install)
  fi

  # Ensure firebase_app_distribution plugin is installed
  if [ -d "$ANDROID_DIR/fastlane" ]; then
    echo -e "${GREEN}Fastlane environment verified.${NC}"
  fi
}

build_apk_fastlane() {
  print_header
  echo -e "${YELLOW}${BOLD}Mode: Build Release APK via Fastlane${NC}"
  echo -e "Current Version: ${GREEN}$(get_current_version)${NC}\n"

  echo -e "${BLUE}Starting Fastlane build_apk lane (Will auto-increment build number)...${NC}\n"
  if command -v bundle &> /dev/null && [ -f "$ANDROID_DIR/Gemfile" ]; then
    (cd "$ANDROID_DIR" && bundle exec fastlane android build_apk)
  else
    (cd "$ANDROID_DIR" && fastlane android build_apk)
  fi

  echo -e "\n${GREEN}${BOLD}✔ Release APK Build Completed Successfully!${NC}"
  echo -e "Updated Version: ${CYAN}$(get_current_version)${NC}"
  echo -e "APK Output: ${BOLD}build/app/outputs/flutter-apk/app-release.apk${NC}\n"
}

distribute_firebase_fastlane() {
  print_header
  echo -e "${PURPLE}${BOLD}Mode: Distribute to Firebase App Distribution via Fastlane${NC}"
  echo -e "Current Version: ${GREEN}$(get_current_version)${NC}\n"

  # Prompt for optional custom release notes
  read -rp "$(echo -e "${CYAN}Enter Release Notes [Leave blank for default]: ${NC}")" CUSTOM_NOTES
  if [ -z "$CUSTOM_NOTES" ]; then
    CUSTOM_NOTES="Release build $(get_current_version) - Automated deployment via Fastlane"
  fi

  # Prompt for optional custom tester groups
  read -rp "$(echo -e "${CYAN}Enter Tester Groups [Leave blank for 'notester-tester']: ${NC}")" CUSTOM_GROUPS
  if [ -z "$CUSTOM_GROUPS" ]; then
    CUSTOM_GROUPS="notester-tester"
  fi

  echo -e "\n${BLUE}Exporting Environment Variables...${NC}"
  export RELEASE_NOTES="$CUSTOM_NOTES"
  export FIREBASE_TESTER_GROUPS="$CUSTOM_GROUPS"
  export FIREBASE_APP_ID="${FIREBASE_APP_ID:-$DEFAULT_APP_ID}"

  echo -e "${BLUE}Starting Fastlane distribute_firebase lane...${NC}\n"
  if command -v bundle &> /dev/null && [ -f "$ANDROID_DIR/Gemfile" ]; then
    (cd "$ANDROID_DIR" && bundle exec fastlane android distribute_firebase)
  else
    (cd "$ANDROID_DIR" && fastlane android distribute_firebase)
  fi

  echo -e "\n${GREEN}${BOLD}✔ Firebase App Distribution Deployment Completed Successfully!${NC}"
  echo -e "Updated Version: ${CYAN}$(get_current_version)${NC}\n"
}

show_menu() {
  print_header
  echo -e "Current App Version in pubspec.yaml: ${GREEN}${BOLD}$(get_current_version)${NC}\n"
  echo -e "${BOLD}Please select an option:${NC}"
  echo -e "  ${GREEN}1)${NC} Build Release APK (Increments build number in pubspec.yaml)"
  echo -e "  ${PURPLE}2)${NC} Distribute to Firebase App Distribution (Fastlane CI/CD Pipeline)"
  echo -e "  ${YELLOW}3)${NC} Run Flutter Clean & Pub Get"
  echo -e "  ${RED}4)${NC} Exit"
  echo ""
}

main() {
  while true; do
    show_menu
    read -rp "$(echo -e "${BOLD}Select choice [1-4]: ${NC}")" CHOICE
    case $CHOICE in
      1)
        check_fastlane_dependencies
        build_apk_fastlane
        read -rp "Press Enter to return to main menu..."
        ;;
      2)
        check_fastlane_dependencies
        distribute_firebase_fastlane
        read -rp "Press Enter to return to main menu..."
        ;;
      3)
        echo -e "\n${BLUE}Cleaning Flutter project...${NC}"
        flutter clean
        flutter pub get
        echo -e "${GREEN}Clean completed successfully!${NC}\n"
        read -rp "Press Enter to return to main menu..."
        ;;
      4)
        echo -e "\n${GREEN}Exiting deployment script. Goodbye!${NC}\n"
        exit 0
        ;;
      *)
        echo -e "\n${RED}Invalid option: $CHOICE${NC}\n"
        sleep 1
        ;;
    esac
  done
}

main
