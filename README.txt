TOOLIX LIBRARY

App Name: Toolix
Package Name: com.toolix.toolbox

Included in main.dart:
- Splash Screen
- Dashboard
- Tools CRUD
- Search
- Categories
- Locations
- Borrow and Return Tools
- Maintenance Records
- Maintenance Due Counter
- Dark Mode
- Settings
- Privacy Policy
- Terms & Conditions
- SharedPreferences Offline Storage

Add to pubspec.yaml:

dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.5.3

Add your logo:

flutter:
  uses-material-design: true
  assets:
    - assets/logo.png

Put the Toolix logo at:
assets/logo.png

Then run:
flutter clean
flutter pub get
flutter analyze
flutter run
