# WASLAH / WAYNOH Project Technical Report

## 1. Project Overview
**Application Name**: Waynoh-App (Waslah)
**Architecture**: Modern Full-Stack Web Application
- **Frontend**: React (Vite) Single Page Application
- **Backend**: Python FastAPI with AI capabilities
- **Database & Infrastructure**: Google Firebase (Firestore, Auth, Storage)
- **AI Engine**: Custom Visual Search using OpenAI CLIP & FAISS

---

## 2. Logic Flow & Architecture

### Backend Logic (`backend-api/`)
The backend serves as the brain of the application, handling data persistence and advanced AI features.

*   **AI Visual Search Engine**:
    *   **Core Technology**: Uses **CLIP (Contrastive Language-Image Pretraining)** to "understand" images and **FAISS (Facebook AI Similarity Search)** for high-speed retrieval.
    *   **Embedding Process**: When a product image is uploaded, the backend resizes it to 224x224, normalizes it, and converts it into a **512-dimensional vector embedding**.
    *   **Search Logic**: When a user searches with an image:
        1.  The image is processed into a vector.
        2.  FAISS calculates the cosine similarity (dot product) between this vector and all stored product vectors.
        3.  The top closest matches are returned with a "similarity score" (e.g., >0.7 is Excellent, >0.5 is Good).

*   **API Framework**: Built with **FastAPI**.
    *   **Asynchronous**: Uses `async/await` for high performance, especially for I/O bound tasks like database reading and image uploading.
    *   **CORS**: Configured to allow connections from local development ports (5173, 5174, 3000).

### Frontend Logic (`client/src/`)
The frontend is a responsive React application.

*   **Routing (`App.jsx`)**:
    *   Uses **React Router v7** for navigation.
    *   **Role-Based Protection**: Routes like `/adminpage` and `/storedashboard` check the user's `position` (role) and redirect unauthorized users.
*   **Session Management**:
    *   Custom session logic (`session.js` & `App.jsx`) persists user state in `localStorage` and syncs across tabs using event listeners.
*   **Data Integration**:
    *   Communicates with the backend via REST API (`api.js`) and directly with Firebase for some services.

---

## 3. Data Properties (Data Models)

The application relies on structured data models stored in Firestore.

### **Product Properties**
*   **`id`**: Unique identifier.
*   **`name_ar`**: Product name (Arabic).
*   **`price`**: Cost of the item.
*   **`shop_id`**: ID of the store selling the item.
*   **`image_url`**: URL to the primary image in Firebase Storage.
*   **`images`**: Array of URLs for additional images.
*   **`vector_embedding`**: [Internal] Array of 512 floats representing the image AI signature.
*   **`category`**: Product category (e.g., Clothing, Perfumes).
*   **`sizes`**: Available sizes (Optional).
*   **`colors`**: Available colors (Optional).
*   **`description`**: Detailed text description.
*   **`discount_percent` / `discount_end`**: Promotional data.

### **Store Properties**
*   **`id`**: Unique store identifier.
*   **`name`**: Display name.
*   **`owner_uid`**: Link to the User ID who owns the store.
*   **`location` / `location_url`**: Physical address details.
*   **`working_hours`**: JSON object defining open/close times per day.
*   **`logoUrl` / `bannerUrl`**: Branding images.
*   **`isVerified`**: Boolean status for trusted stores.
*   **`category`**: Store type.

### **User Properties**
*   **`uid`**: Firebase Authentication ID.
*   **`email`**: User email.
*   **`name`**: Display name.
*   **`position`**: Role determining access level:
    *   `"admin"`: Full access to Admin Dashboard.
    *   `"store"`: Access to Store Dashboard.
    *   `"user"`: Regular shopping access.
*   **`store_id`**: (If position is store) Link to their specific store.

---

## 4. Key Features

### **1. AI-Powered Visual Search**
*   **Description**: Users can upload a photo (e.g., a picture of a dress they like) to find similar products in the catalog.
*   **Mechanism**: The backend analyzes the visual features of the uploaded photo and matches them against the entire product database in milliseconds.

### **2. Multi-Role Dashboard System**
*   **Admin Dashboard**:
    *   View global statistics (Total Users, Stores, Products).
    *   Monitor recent activity.
    *   Manage AI indices (Rebuild/Refresh embeddings).
    *   Create new users/stores manually.
*   **Store Dashboard**:
    *   **Product Management**: Add, Edit, Delete products with image support.
    *   **Offers**: Manage discounts and sales.
    *   **Hours**: Update store opening/closing times.

### **3. Chat System**
*   **Real-Time Messaging**: Users can chat directly with store owners.
*   **Context**: Chats are likely contextual to the store or product.

### **4. Modern E-Commerce UI**
*   **Components**:
    *   **`Hero.jsx`**: Carousel/Banner for promotions.
    *   **`ProductCard.jsx` / `StoreCard.jsx`**: Reusable cards with hover effects and skeletal loading states.
    *   **`ImageSearch.jsx`**: specialized component for handling image uploads and search results.
*   **Design**: Responsive design with a focus on visual imagery (WebP support).

### **5. Security & Auth**
*   **Authentication**: Password-based login backed by Firebase Auth.
*   **Authorization**: Middleware-like checks in the Router to prevent unauthorized access to Admin/Store pages.
