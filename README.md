# EventApp

A mobile event management application developed using Flutter and Firebase. EventApp allows users to discover, create, join, and manage public and private events through a modern and intuitive interface.

## Features

### User Features

- User registration and authentication
- Password reset
- Event discovery and search
- Event details and participant lists
- Public event participation
- Private event access via invitation codes
- Upcoming and past event tracking
- User profile management
- Account settings and password management

### Event Management Features

- Create public and private events
- Generate invitation codes
- Edit, cancel, and delete events
- View and manage event participation information
- Dedicated event management panel

## Application Screenshots

| Login | Register | Events |
|:---:|:---:|:---:|
| <img src="screenshots/EventApp_screenshots/Login.png" width="220"/> | <img src="screenshots/EventApp_screenshots/Register.png" width="220"/> | <img src="screenshots/EventApp_screenshots/Events.png" width="220"/> |

| Event Details | Profile | Management |
|:---:|:---:|:---:|
| <img src="screenshots/EventApp_screenshots/Event-Detail.png" width="220"/> | <img src="screenshots/EventApp_screenshots/Profil.png" width="220"/> | <img src="screenshots/EventApp_screenshots/Management.png" width="220"/> |



## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud-based database |
| Firebase Core | Firebase integration |
| Google Fonts | Typography |
| Flutter SVG | Vector graphics |

## Project Structure

```
EventApp/
├── lib/
│   ├── models/
│   ├── screens/
│   ├── widgets/
│   └── main.dart
├── assets/
│   ├── icons/
│   └── pictures/
├── android/
├── web/
├── windows/
├── test/
├── pubspec.yaml
└── README.md
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK 3.9.2 or compatible version
- Android Studio or Visual Studio Code
- Firebase project

### Installation

Clone the repository:

```bash
git clone https://github.com/YOUR_USERNAME/EventApp.git
cd EventApp
```

Install dependencies:

```bash
flutter pub get
```

Configure your own Firebase project and enable:

- Firebase Authentication (Email/Password)
- Cloud Firestore
- Appropriate Firestore security rules

Add your Firebase Android configuration file (`google-services.json`) to `android/app/`.

Run the application on an Android emulator or physical device:

```bash
flutter run
```

## Database Structure

The application uses Cloud Firestore to store and manage:

- User profiles
- Event information
- Event participants
- Invitation codes
- Invited events

## Security

Firebase service account credentials and local configuration files are excluded from the repository. Developers must configure their own Firebase environment before running the application.

## Future Improvements

- Push notification integration
- Profile image upload
- Event recommendations
- QR code-based event check-in
- Additional automated tests

## Author

Developed as a Computer Engineering project focusing on mobile application development, cloud database integration, and event management systems.,
samples, guidance on mobile development, and a full API reference.
