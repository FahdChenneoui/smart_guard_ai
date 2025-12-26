Safari AI - README
Safari AI is a high-performance mobile application built with Flutter that leverages Machine Learning to provide advanced visual analysis tools.

🚀 Key Features
* Object Identification: Uses Google ML Kit to detect objects with real-time confidence scores.

* OCR Scanner: Extract text from images using high-accuracy optical character recognition.

* History Tracking: Automatically saves scans to Cloud Firestore and images to Cloudinary via HistoryService.

* Dynamic Theme & Localization: Supports Dark/Light modes and English, French, and Arabic languages through a SettingsProvider.

* User Management: Secure authentication and profile management using Firebase Auth.

🛠️ Technical Stack
* Frontend: Flutter (Dart).

* AI Engine: Google ML Kit Vision API.

* Backend: Firebase (Authentication & Firestore).

* Image Hosting: Cloudinary.

* State Management: Provider.

📁 Project Structure
* lib/screens/: UI components like ObjectDetectionScreen and HomeScreen.

* lib/services/: Logic for authentication and history management.

* lib/providers/: Global state for app settings and themes.

* lib/models/: Data structures for the application.
