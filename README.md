# Resolutioner

A Flutter app to help you set, track, and achieve your goals using SMART criteria analysis powered by AI.

## Features

- **Goal Planning**: Create plans with different timeframes (daily, weekly, monthly, yearly, or lifelong goals)
- **SMART Analysis**: AI-powered analysis of your goals using the SMART criteria (Specific, Measurable, Achievable, Realistic, Time-bound)
- **AI Suggestions**: Get personalized suggestions to help you achieve your goals
- **Calendar View**: Visualize your plans on a calendar based on target dates
- **Progress Tracking**: Mark goals as completed or track why they weren't achieved
- **Failure Analysis**: Get AI insights on how to improve when goals aren't met

## Tech Stack

- **Flutter** - Cross-platform mobile development
- **Firebase Firestore** - Real-time database for storing plans
- **Google Gemini AI** - AI-powered goal analysis and suggestions
- **Provider** - State management
- **Table Calendar** - Calendar view widget
+
## Getting Started

### Prerequisites

- Flutter SDK (^3.10.4)
- A Firebase project
- A Google Gemini API key

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/mikeylim/resolutioner.git
   cd resolutioner
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Set up environment variables:
   ```bash
   cp .env.example .env
   ```
   Edit `.env` and add your Gemini API key:
   ```
   GEMINI_API_KEY=your_api_key_here
   ```

4. Set up Firebase:
   - Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
   - Enable Cloud Firestore
   - Add your Android/iOS app to the project
   - Download and add the configuration files:
     - `google-services.json` for Android (place in `android/app/`)
     - `GoogleService-Info.plist` for iOS (place in `ios/Runner/`)

5. Run the app:
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── main.dart              # App entry point
├── firebase_options.dart  # Firebase configuration
├── models/
│   └── plan.dart          # Plan and SmartAnalysis models
├── providers/
│   └── plan_provider.dart # State management
├── screens/
│   ├── home_screen.dart       # Main screen with list/calendar views
│   ├── calendar_screen.dart   # Calendar view
│   ├── plan_detail_screen.dart # Plan details and AI analysis
│   └── add_plan_screen.dart   # Create/edit plans
└── services/
    ├── firestore_service.dart # Database operations
    └── gemini_service.dart    # AI integration
```

## License

This project is licensed under the MIT License.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
