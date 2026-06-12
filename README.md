# Lynk Jo

**Lynk Jo** is a full-stack e-commerce marketplace platform connecting local stores with customers. Built for the Palestinian market with Arabic-first UX, visual AI search, and multi-role dashboards (customer, merchant, admin).

**Live:** [lynkjo.com](https://lynkjo.com)

## Tech Stack

| Layer | Technology |
|-------|------------|
| Web client | React (Vite), Tailwind CSS |
| Mobile app | Flutter (iOS & Android) |
| API | Python FastAPI |
| Database & Auth | Firebase (Firestore, Auth, Storage) |
| Search | Meilisearch |
| AI | CLIP + FAISS visual similarity search |
| Media | Cloudinary |

## Project Structure

```
waynoh-app/
├── client/          # React web application
├── flutter_app/     # Flutter mobile application
├── backend-api/     # FastAPI backend
├── model/           # AI visual search microservice
└── scripts/         # Deployment helpers
```

## Features

- Product catalog with categories, filters, and favorites
- Image-based visual search (upload a photo, find similar products)
- Store dashboards for merchants (inventory, orders, analytics)
- Admin panel (stores, users, banners, subscriptions)
- Real-time chat between customers and stores
- Push notifications (Firebase Cloud Messaging)
- Multi-city delivery support

## Getting Started

### Prerequisites

- Node.js 18+
- Python 3.11+
- Flutter 3.x
- Firebase project
- Docker (optional, for Meilisearch & Redis)

### Backend

```bash
cd waynoh-app/backend-api
cp .env.example .env
# Edit .env with your credentials
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
```

Place your Firebase service account JSON as `service-account.json` in `backend-api/`.

### Web Client

```bash
cd waynoh-app/client
cp .env.example .env
# Edit .env with Firebase and API URL
npm install
npm run dev
```

### Flutter App

```bash
cd waynoh-app/flutter_app
flutter pub get
# Configure Firebase:
#   cp android/app/google-services.json.example android/app/google-services.json
#   cp ios/Runner/GoogleService-Info.plist.example ios/Runner/GoogleService-Info.plist
#   Update lib/firebase_options.dart (or run flutterfire configure)
flutter run
```

## Environment Variables

See example files:

- `waynoh-app/backend-api/.env.example`
- `waynoh-app/client/.env.example`

Never commit `.env`, `service-account.json`, or platform Firebase config files with real keys.

## Documentation

- [Technical Report](TECHNICAL_REPORT.md) — architecture, data models, and API overview

## License

This repository is shared for portfolio and demonstration purposes. Contact the author for commercial use.
