FROM python:3.11-slim

WORKDIR /app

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

COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip setuptools && \
    pip install --no-cache-dir -r requirements.txt

COPY . .

RUN mkdir -p faiss_data

EXPOSE 8001

CMD echo "Starting AI Service on Port: ${PORT:-8001}" && \
    uvicorn main:app --host 0.0.0.0 --port ${PORT:-8001} --workers 1 --no-access-log
