# 🌸 Miora – Personal Diary App

## 📌 About the Project

Miora is a Flutter-based mobile application designed to provide users with a digital space to record their thoughts, daily experiences and personal memories.

The application aims to make personal journaling simple and convenient through a user-friendly interface.

## ✨ Key Features

- Personal diary application.
- Digital journaling experience.
- User-friendly application interface.
- Flutter-based cross-platform development.

*Note: Refer to the implemented application for the complete list of available features.*

## 🛠️ Technologies Used

- **Flutter:** Framework used to develop the mobile application.
- **Dart:** Programming language used to write application logic.
- **Android SDK:** Tools required to build and run the Android application.
- **Git:** Version control system.
- **GitHub:** Platform used to host the project source code.
- **Antigravity IDE:** Development environment used for the project.

## 💻 Software Requirements

Install the following software before executing the project.

### 1. Flutter SDK

**Purpose:** Flutter is the main framework used to build and run the Miora application.

**Installation:**
1. Visit https://docs.flutter.dev/install
2. Download the Flutter SDK for your operating system.
3. Extract the downloaded SDK.
4. Add the Flutter `bin` directory to your system PATH.
5. Open a new terminal and execute:

```bash
flutter --version
```

### 2. Dart SDK

**Purpose:** Dart is the programming language used to develop Flutter applications. It handles application logic, functions, classes and UI behavior.

**Installation:** Dart SDK is included with Flutter SDK. A separate installation is generally not required.

Verify using:

```bash
dart --version
```

### 3. Android Studio

**Purpose:** Android Studio provides Android SDK tools and Android Emulator. These tools allow developers to execute and test Flutter applications on virtual or physical Android devices.

**Installation:**
1. Visit https://developer.android.com/studio
2. Download and install Android Studio.
3. Open Android Studio.
4. Open SDK Manager.
5. Install the required Android SDK platform and Android SDK Platform Tools.
6. Open Device Manager and create an Android Virtual Device (Emulator).

### 4. Antigravity IDE / Visual Studio Code

**Purpose:** An IDE (Integrated Development Environment) is used to write, edit, debug and manage project files.

**Installation:**
- Antigravity: https://antigravity.google/
- VS Code: https://code.visualstudio.com/

Open the IDE and open the downloaded Miora project folder.

### 5. Git

**Purpose:** Git is a version control tool used to clone the GitHub repository and manage project changes.

**Installation:**
1. Visit https://git-scm.com/downloads
2. Download Git for your operating system.
3. Install it using the setup instructions.
4. Verify installation:

```bash
git --version
```

### 6. Google Chrome (Optional)

**Purpose:** Chrome can be used to run the web version of the Flutter application, provided that the project supports Flutter Web.

Download: https://www.google.com/chrome/

---

## 🚀 Project Installation and Setup

Follow these steps to download and configure the Miora project.

### Step 1: Clone the GitHub Repository

Open PowerShell or the terminal and execute:

```bash
git clone https://github.com/Keerthika150607/Miroa-2.git
```

This downloads the project source code from GitHub.

### Step 2: Open the Project Folder

```bash
cd Miroa-2
```

This moves the terminal into the downloaded project directory.

### Step 3: Open the Project in an IDE

1. Open Antigravity IDE, VS Code or Android Studio.
2. Select Open Folder.
3. Choose the Miora project folder.
4. Wait for the project files to load.

### Step 4: Install Dependencies

Execute:

```bash
flutter pub get
```

This command downloads the packages and dependencies listed in `pubspec.yaml`, which are required by the application.

### Step 5: Check Flutter Configuration

Execute:

```bash
flutter doctor
```

This checks the Flutter installation and identifies missing development tools or configuration issues.

For Android SDK licenses, execute:

```bash
flutter doctor --android-licenses
```

Review and accept the required licenses.

### Step 6: Connect an Android Device

You can run the application using either:

**Option A – Android Emulator**
- Open Android Studio.
- Go to Device Manager.
- Start an existing Android Emulator.

**Option B – Physical Android Device**
- Connect your Android phone using USB.
- Enable Developer Options and USB Debugging.
- Allow the computer connection when prompted.

Check available devices:

```bash
flutter devices
```

### Step 7: Execute the Miora Application

Open the project root directory in the terminal and execute:

```bash
flutter run
```

Flutter will build and launch the Miora application on the selected device.

---

## 🌐 Running the Web Version (Optional)

If Flutter Web is supported by the project, execute:

```bash
flutter run -d chrome
```

This launches the application in Google Chrome.

## 📦 Build an Android APK (Optional)

To generate an Android APK for testing:

```bash
flutter build apk --debug
```

For a release build:

```bash
flutter build apk --release
```

The generated APK can be found under:

`build/app/outputs/flutter-apk/`

## 🔧 Common Commands

| Command | Purpose |
|---|---|
| `flutter doctor` | Checks Flutter setup |
| `flutter pub get` | Installs project dependencies |
| `flutter devices` | Lists connected devices |
| `flutter run` | Executes the application |
| `flutter clean` | Clears generated build files |
| `flutter analyze` | Checks Dart code for issues |
| `flutter test` | Runs project tests |
| `flutter build apk` | Builds an Android APK |

## 📁 Project Structure

The project contains Flutter application source files, platform-specific folders, dependency configuration and test files.

- `lib/` – Main Dart application source code.
- `android/` – Android-specific project configuration.
- `ios/` – iOS-specific project configuration.
- `web/` – Web platform configuration, if supported.
- `test/` – Application test files.
- `assets/` – Application assets, if configured.
- `pubspec.yaml` – Project dependencies and configuration.
- `README.md` – Project documentation.

## 🎯 Project Objective

To develop a convenient digital journaling application that allows users to record and revisit their personal experiences and memories.

## 🔮 Future Enhancements

- Improved diary organization.
- Additional personalization options.
- Enhanced user experience.
- Additional journaling features.

## 👩‍💻 Developer

Developed using Flutter and Dart.

## 📄 License

Refer to the repository for licensing information.

---

**Made with ❤️ using Flutter**
