# Python FastAPI with AI Models (CLIP, YOLO, FAISS)
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies for OpenCV and image processing
RUN apt-get update && apt-get install -y \
    git \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender-dev \
    libgomp1 \
    ffmpeg \
    libgl1 \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first for better caching
COPY requirements.txt .

# Install Python dependencies + Gunicorn
RUN pip install --no-cache-dir --upgrade pip setuptools && \
    pip install --no-cache-dir -r requirements.txt && \
    pip install --no-cache-dir gunicorn

# Copy the rest of the application
COPY . .

EXPOSE 8000

# Workers formula: (2 × CPU_COUNT) + 1  — override via WORKERS env var
# AI models are no longer loaded here (separate ai-service handles that)
CMD echo "Starting on Port: ${PORT:-8000} with ${WORKERS:-4} workers" && \
    gunicorn main:app \
      --worker-class uvicorn.workers.UvicornWorker \
      --workers ${WORKERS:-4} \
      --bind 0.0.0.0:${PORT:-8000} \
      --timeout 120 \
      --access-logfile - \
      --error-logfile -
