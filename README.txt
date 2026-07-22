TOOLIX CORRECTED LIBRARY

App name: Toolix
Package name: com.toolix.toolbox

This corrected version keeps the complete application in:
lib/main.dart

Fixes included:
- Fixed TextEditingController used after dispose in Borrow Tool.
- Fixed the same controller lifecycle risk in Maintenance and Add Category/Location dialogs.
- Added proper dispose methods for ToolFormPage controllers.
- Added proper dispose for the main ToolixStore.
- Rebuilt Borrow and Maintenance bottom sheets as dedicated StatefulWidgets.
- Added SingleChildScrollView and keyboard-aware AnimatedPadding to prevent RenderFlex overflow.
- Added mounted checks, keyboard dismissal, validation, and save-state protection.

Required dependency:
shared_preferences: ^2.5.3

Required asset:
assets/logo.png

Run in your project:
flutter clean
flutter pub get
flutter analyze
flutter run

Note: The source has been structurally reviewed and corrected from the supplied crash log. It still needs flutter analyze/run in your local Flutter SDK because Flutter is not installed in this file-generation environment.
